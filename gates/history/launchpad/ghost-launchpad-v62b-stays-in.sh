#!/usr/bin/env bash
# GHOST V62B: THE TOKENS OF A LAUNCH STAY IN THE POOL, SEEN FROM THE LAUNCHPAD. LOCAL TEST ONLY.
# Nothing is deployed, and no key of yours is used.
#
# What this gate does. It takes a copy of the launchpad's repository, never the repository itself, and adds to
# the copy everything V61B added. The engine is the one of V62A: its program is revision 7, whose door for a
# wallet's own notes refuses a public transfer of a token and an output written as a note of the pool's default
# ring. No line of the launchpad's own code changes for it; what is new is in its tests and in what it says.
#   - Everything V61B ran runs again, on the new engine. On paper against your run of V62A, on the two ledgers
#     of the run, and on the third ledger: the launch, the purchases, the sales, the purchase from inside the
#     pool, what became of every order, and the five takings out of lamports, which go through the changed door.
#   - The two ways a token could leave your ring are tried on the third ledger, by the first buyer, as a wallet
#     that does not use your page could take them: stated and signed with the pool's SDK alone, and proved by
#     your prover. In the open: half of a note of hers, to her own token account. And with nothing in the open:
#     half of the note made a note of the pool's default ring, for another wallet. Your program has to fail both
#     when the node tries them, with its errors 7405 and 7406; nothing may be sent, and nothing may have left.
#   - On paper, the gate's tests read the eight changed copies your run of V62A sent through that door, from the
#     bytes that run kept, as your program reads them: each has to end as that run says it ended.
#   - Then, on a fourth ledger, what was before. Its engine is the program of revision 6, the file your own run
#     of V58A holds: the gate finds that candidate through the V62A candidate, and it has to be as it was
#     sealed. A token is launched and bought there, and the buyer takes the same two ways. Each either lands, or
#     your prover makes no proof of it: the gate takes both and says which. A proof that was made and a
#     transaction that then does not get through stops the gate.
#   - Then the gate looks for itself. On the third ledger: the two instructions that were refused are read here,
#     by the pool's layout, and are ones revision 7 refuses with the errors the node named; of the launched
#     token there are two accounts, the pool's with the whole supply and its creator's with nothing. On the
#     fourth: the engine's program on that ledger is the file of revision 6 and not your run's; a way that
#     landed is read from the validator, its instruction is one revision 7 refuses, and the tokens are where it
#     leads.
# On your machine the pool program is the released one, and it verifies every proof. No machine has made a proof
# of either way out before yours: where this gate was written, a stand-in took the prover's place, and a pool
# that takes the hash of a statement for its proof took the pool's. Whether your prover proves a transaction
# with an output for the default ring, and whether the released pool takes it, this gate shows on the fourth
# ledger, or says that it could not. If a step stops, the gate prints what was said: paste it back.
# What it leaves: the copy, the logs, the service's work folders, and one patch file with everything it added
# and changed. That patch holds all of V61B's and takes its place. The gate changes nothing outside its own new
# folder and the build cache of the workspace: its four ledgers are in that folder, and the validator and the
# service are stopped when the gate ends, however it ends.
#
# What it needs: what V61B needed, with the candidate of V62A in the place of V58A's, and the candidate of V58A
# still where V62A found it. Node.js 22.13 or newer with npm; the launchpad's packages; the pinned Agave 4.3.2
# solana-test-validator the run V62A was made on; cargo and rustup with the toolchain 1.98.1; the workspace's
# own cargo folder; and the local shielded pool prover running on 127.0.0.1:3001 with the four ring proving
# keys. This gate starts no prover and downloads no key. It runs no browser.
#
# What it does not show, and what is not built: see STAYS-IN.md in the candidate, sections 4 and 5.
#
# Usage:  bash ghost-launchpad-v62b-stays-in.sh <workspace> <passed V62A candidate> <launchpad repository>
set -euo pipefail
export LC_ALL=C
say(){ printf 'GHOST V62B %s\n' "$*"; }
stop(){ printf 'V62B stopped: %s\n' "$*" >&2; exit 1; }
# No step of this gate may end it without saying why. One that does is named here, with its line.
trap 'printf "V62B stopped: a step of the gate failed and did not say why (line %s: %s). Paste this line back.\n" "$LINENO" "${BASH_COMMAND:0:200}" >&2' ERR
[[ $# == 3 ]] || { printf 'Arguments must be: <workspace> <passed V62A candidate> <launchpad repository>\n' >&2; exit 2; }
[[ -d "$1" && -d "$2" && -d "$3" ]] || stop 'the workspace, the V62A candidate and the launchpad repository must be folders that exist'
W=$(realpath "$1"); S=$(realpath "$2"); R=$(realpath "$3")
py(){ python3 -I -B "$@"; }
# What a tool printed, without the codes that colour it, and the lines of it that say what failed.
# The validator and the service this gate starts are stopped when the gate ends, however it ends. A service is
# stopped only if what the process runs is the very file this gate built in its own folder. And a gate that stops
# before its end takes away again what is large and tells nothing: the packages it installed in its folder, and
# the blocks of its ledgers. The logs stay.
VPID=; C=
stop_validator(){ if [[ -n "$VPID" ]]; then kill "$VPID" 2>/dev/null || true; wait "$VPID" 2>/dev/null || true; VPID=; fi; }
stop_service(){
  local p
  if [[ -n "$C" && -e "$C/bin/ghost-service" ]]; then
    for p in /proc/[0-9]*; do if [[ "$p/exe" -ef "$C/bin/ghost-service" ]]; then kill -9 "${p#/proc/}" 2>/dev/null || true; fi; done
  fi
}
leave(){
  local ledger
  # Whoever tells the gate to end while it is leaving is not heard: it is on its way out.
  trap '' INT TERM
  stop_service
  stop_validator
  if [[ -n "$C" && -d "$C/repo/node_modules" ]]; then find "$C/repo/node_modules" -maxdepth 0 -exec rm -rf {} + 2>/dev/null || true; fi
  for ledger in ledger ledger-service ledger-flows ledger-before; do
    if [[ -n "$C" && -d "$C/$ledger" ]]; then find "$C/$ledger" -mindepth 1 -maxdepth 1 ! -name genesis.bin -exec rm -rf {} + 2>/dev/null || true; fi
  done
  if [[ -n "$C" && -d "$C/home" ]]; then find "$C/home" -maxdepth 0 -exec rm -rf {} + 2>/dev/null || true; fi
}
trap leave EXIT
trap 'printf "V62B stopped: it was told to end\n" >&2; exit 130' INT TERM
plain(){ sed 's/\x1b\[[0-9;]*[A-Za-z]//g' "$1"; }
show(){ plain "$1" | grep -E "$2" | head -n 30 >&2 || true; }
command -v python3 >/dev/null || stop 'python3 was not found'
for tool in tar diff patch cmp sha256sum find xargs sort mktemp realpath sed grep env tail cat cargo rustup; do command -v "$tool" >/dev/null || stop "a tool this gate needs was not found: $tool (on Ubuntu: sudo apt install $tool)"; done
command -v node >/dev/null || stop 'node was not found: the launchpad needs Node.js 22.13 or newer'
command -v npm >/dev/null || stop 'npm was not found: the launchpad needs Node.js 22.13 or newer, with npm'
NODE=$(node --version); py -c "import sys;v=sys.argv[1].lstrip('v').split('.');sys.exit(0 if (int(v[0]),int(v[1]))>=(22,13) else 1)" "$NODE" || stop "node is $NODE; the launchpad needs 22.13 or newer"

# ---- what the service needs to be built and to prove: the workspace's own cargo folder, the toolchain, the prover
[[ -d "$W/cargo" && -d "$W/home" ]] || stop "the workspace has no cargo folder and home of its own ($W/cargo, $W/home): it is not the workspace the engine gates built in"
RUSTUP_DIR=$(realpath "${RUSTUP_HOME:-$HOME/.rustup}")
# The build environment of the engine gates, so that what they built is used again. Nothing is downloaded.
local_run(){ env -i HOME="$W/home" CARGO_HOME="$W/cargo" RUSTUP_HOME="$RUSTUP_DIR" RUSTUP_TOOLCHAIN=1.98.1 PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb CARGO_NET_OFFLINE=true NO_PROXY=127.0.0.1,localhost "$@"; }
local_run rustc --version 2>/dev/null | grep -Eq '^rustc 1\.98\.1([[:space:]]|$)' || stop 'the Rust toolchain 1.98.1 the engine gates build with was not found by rustup'
# The local shielded pool prover must already be running on loopback, and it must list the four ring proving keys
# the service needs, with the digests the published SDK 0.10.0 pins. This gate neither starts a prover nor
# downloads a key. Whether the key files are in the prover's folder shows when the first ring proof is asked for.
py - <<'V62B_PROVER' || stop 'the local prover is not ready for this gate: the line above says why. Nothing was made.'
import json, sys, urllib.request
opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
def no(why):
    print(why, file=sys.stderr); sys.exit(1)
try:
    with opener.open('http://127.0.0.1:3001/health', timeout=5) as r: assert r.status == 200
except Exception:
    no('The local shielded pool prover is not answering on http://127.0.0.1:3001/health. Start it, then run this command again.')
WANT = {'transfer_eddsa_ring_1_2.key': 'be870f661af275e750811807628d07117a6ff353d6dd69695e16940bbea4f016',
        'transfer_ring_1_2.key': '22437f8f22194cb10bf8938a4c66c634d75f6d2abf4c8ed0b1f4c4e3ba9a09fe',
        'transfer_ring_2_4.key': '4695b1c2e454fd05c6a50f1deb35bb93df2951caa948a8ce187379d149892b21',
        'transfer_ring_3_4.key': 'f24e44410cb5d321676da222f7c29d3d2f018f89ad8f94fc0ae4a678930574dd'}
try:
    with opener.open('http://127.0.0.1:3001/proving-keys', timeout=30) as r: listed = {k.get('name'): k for k in json.load(r).get('keys', [])}
except Exception:
    no('The local prover answers, but not with a list of its proving keys on /proving-keys.')
bad = [n for n, h in WANT.items() if [a.get('sha256') for a in listed.get(n, {}).get('artifacts', []) if a.get('format') == 'gnark'] != [h]]
if bad: no('The local prover does not list these ring proving keys with the digest SDK 0.10.0 pins: ' + ', '.join(bad) + '.')
print('GHOST V62B the prover lists the four ring proving keys with the pinned digests')
V62B_PROVER
# The same prover is asked by one more asker in this gate: the launchpad's tests have it prove, with the pool's
# SDK for JavaScript, the eight orders of the run that were made of notes, and then a wallet's sale. Where it is,
# as that SDK takes an address; and what the tests have to say of those proofs when they are done.
PROVER_URL=http://127.0.0.1:3001
PROVED_BY="its proof was made by the pool's prover at $PROVER_URL"
PROVED_ON_PAPER="the pool's prover at $PROVER_URL made a proof of each of the 8"

# ---- the run of the engine: a candidate the gate V62A sealed, and that still is as it was sealed
[[ "$(basename "$S")" == tokens-stay-v62a.* ]] || stop "the second argument is not a candidate of the gate V62A (tokens-stay-v62a.*): $S. This gate needs the engine whose program keeps the tokens of a launch in the pool: run the gate V62A first, and give this gate the candidate it makes"
[[ -s "$S/evidence/v62a-results.sha256" && -s "$S/evidence/gate-status.json" ]] || stop "the V62A candidate has no seal: that gate did not pass there"
(cd "$S" && sha256sum --quiet -c evidence/v62a-results.sha256) || stop 'the V62A candidate is not as its gate sealed it'
py -c "import json,sys;s=json.load(open(sys.argv[1]));sys.exit(0 if s.get('suite_revision')=='V62A' and s.get('the_suite')=='PASSED_LOCAL_VALIDATOR_SEEDED_KEYS' and s.get('the_numbers_of_the_pool')=='PASSED_LOCAL_VALIDATOR_SEEDED_KEYS' and s.get('the_refunds_of_the_service')=='PASSED_LOCAL_VALIDATOR_SEEDED_KEYS' and s.get('tokens_stay_in')=='PASSED_LOCAL_VALIDATOR_SEEDED_KEYS' and s.get('program_source_changes')==6 else 1)" "$S/evidence/gate-status.json" || stop 'the V62A candidate does not say that the suite, the numbers of the pool, the refunds of the service and the rule that tokens stay in passed'
say "the run of the engine: $S ($(wc -l < "$S/evidence/v62a-results.sha256") sealed files, as sealed)"
# ---- the engine as it was before: the program of revision 6, in the candidate of V58A that V62A started from
# The V62A candidate wrote down where it found the candidates before it; the last of them is the candidate of V58A.
# Nothing of it is used here but its program file: the file V52A built, which every run up to V58A loaded.
[[ -s "$S/evidence/prior-paths.txt" && $(wc -l < "$S/evidence/prior-paths.txt") == 24 ]] || stop 'the V62A candidate does not say where the twenty-four candidates before it are'
B=$(tail -n 1 "$S/evidence/prior-paths.txt")
[[ -n "$B" && -d "$B" && "$(basename "$B")" == refunds-v58a.* && "$(dirname "$B")" == "$W" ]] || stop "the candidate of V58A that the gate V62A started from is not where that gate found it: $B. This gate takes the engine's program of revision 6 from it. If it was removed, run the gate V58A again, then V62A, and give this gate the candidate V62A makes"
[[ -s "$B/evidence/v58a-results.sha256" && -s "$B/evidence/program.sha256" && -s "$B/sbf/ghost_atomic_cpi_gate.so" && -s "$B/program/src/lib.rs" ]] || stop "the V58A candidate has no seal, or no program: $B"
(cd "$B" && sha256sum --quiet -c evidence/v58a-results.sha256) || stop "the V58A candidate is not as its gate sealed it: $B"
(cd "$B" && sha256sum --quiet -c evidence/program.sha256) || stop 'the program file of the V58A candidate is not the one that candidate wrote down'
cmp -s "$B/program/src/lib.rs" "$S/reference/v58a/lib.rs" || stop 'the source of the program in the V58A candidate is not the source of revision 6 the V62A candidate keeps'
if cmp -s "$B/sbf/ghost_atomic_cpi_gate.so" "$S/sbf/ghost_atomic_cpi_gate.so"; then stop 'the program file of the V58A candidate is the program file of the V62A candidate: there is no engine as it was before'; fi
say "the engine as it was before: the program file of $B ($(cut -c1-16 "$B/evidence/program.sha256"), revision 6); the run's is $(cut -c1-16 "$S/evidence/program.sha256"), revision 7"

# ---- the launchpad's repository: read, never written to
[[ -s "$R/package.json" && -s "$R/package-lock.json" && -d "$R/shared/src" && -s "$R/server/src/index.ts" && -s "$R/web/vite.config.ts" && -s "$R/tsconfig.node.json" && -s "$R/web/tsconfig.json" ]] || stop "the third argument is not the launchpad's repository: $R"
py -c "import json,sys;p=json.load(open(sys.argv[1]));sys.exit(0 if p.get('name')=='privacycash-fun' and p.get('dependencies',{}).get('@heliuslabs/spr')=='0.9.0-alpha' else 1)" "$R/package.json" || stop "the repository is not privacycash-fun with @heliuslabs/spr pinned to 0.9.0-alpha: this gate was written against that"
case "$R/" in "$W"/*) stop 'the launchpad repository must not be inside the workspace';; esac
for name in shared/src/ghost-engine/profile.ts shared/src/ghost-engine/doors.ts shared/src/ghost-engine/order.ts shared/src/ghost-engine/instructions.ts shared/src/ghost-engine/draw.ts shared/src/ghost-engine/index.ts server/src/ghost-engine.ts web/ghost-engine.html web/src/ghost-engine.ts web/src/ghost-engine.css web/src/pages/ghost-engine.ts docs/GHOST_ENGINE.md tests/ghost-engine-run.ts tests/ghost-engine-profile.test.ts tests/ghost-engine-doors.test.ts tests/ghost-engine-order.test.ts tests/ghost-engine-http.test.ts tests/ghost-engine-web.test.ts tests/ghost-engine-instructions.test.ts tests/ghost-engine-ledger.test.ts tests/ghost-engine-service.test.ts shared/src/ghost-engine/mint.ts shared/src/ghost-engine/site.ts shared/src/ghost-engine/flows.ts web/src/ghost-engine-wallet.ts tests/ghost-engine-pool.ts tests/ghost-engine-stand.ts tests/ghost-engine-mint.test.ts tests/ghost-engine-flows.test.ts tests/ghost-engine-launch.test.ts shared/src/ghost-engine/notes.ts tests/ghost-engine-notes.test.ts shared/src/ghost-engine/spend.ts tests/ghost-engine-tree.ts tests/ghost-engine-spend.test.ts shared/src/ghost-engine/fate.ts tests/ghost-engine-exits.ts tests/ghost-engine-exits.test.ts tests/ghost-engine-before.test.ts; do [[ ! -e "$R/$name" ]] || stop "the repository already has $name: this gate adds it, and does not overwrite. If the patch of an earlier gate was put into this repository, give this gate a copy of the repository as it was before that patch: this gate's patch holds all of the earlier one's"; done
fingerprint(){ (cd "$R" && { find shared server web tests docs -path web/dist -prune -o -type f -print0 2>/dev/null; printf '%s\0' package.json package-lock.json; } | sort -z | xargs -0 sha256sum | sha256sum | cut -c1-64); }
BEFORE=$(fingerprint)

C=$(mktemp -d "$W/launchpad-v62b.XXXXXX"); mkdir -p "$C/evidence" "$C/repo"
say "candidate: $C"
# The copy: everything but what is installed, built or secret. No .env file is ever read or copied.
(cd "$R" && tar cf - --exclude=./node_modules --exclude=./.git --exclude=./build --exclude=./web/dist --exclude='./.env*' --exclude='./*.log' .) | (cd "$C/repo" && tar xf -) || stop 'the repository could not be copied'
if find "$C/repo" -maxdepth 2 -name '.env*' | grep -q .; then stop 'a .env file was copied: it must not be'; fi
(cd "$C/repo" && find . -type f -print0 | sort -z | xargs -0 sha256sum) > "$C/evidence/repository-as-copied.sha256" || stop 'the copy of the repository could not be listed'
say "the repository was copied without node_modules, .git, build output and .env files: $(wc -l < "$C/evidence/repository-as-copied.sha256") files"

# ---- what this gate adds
mkdir -p "$C/repo/shared/src/ghost-engine"
cat > "$C/repo/shared/src/ghost-engine/profile.ts" <<'V62B_FILE_00'
/**
 * The launch profile of a GHOST market, in whole numbers.
 *
 * A market sells its whole supply along a curve until the curve is complete,
 * and from then on it is a pool of what the curve collected. This file is the
 * arithmetic of that, the same the market's proof relation checks and the
 * GHOST service fills by: floor prices, fees rounded up, the creator's share
 * rounded down. It is here so that a page can say what a number means, and so
 * that a quote can be checked. It decides nothing: a fill is what the service
 * proves and the program accepts.
 *
 * Every amount is a `bigint`: lamports for the quote side, base units of the
 * token for the base side. Nothing here rounds through a floating point
 * number.
 *
 * What the public may see of a market is a view, not its state: a valuation
 * that changes in steps and is rounded (see `MarketView`). The state a view
 * stands for is `stateOfView`. A quote made from it is an estimate.
 */

/** The whole supply of every market's token, in base units. All of it starts on the curve. */
export const SUPPLY = 1_000_000_000_000_000n;
/** What the whole supply is worth at the first price, in lamports: 30 SOL. */
export const START_VALUATION = 30_000_000_000n;
/** What the whole supply is worth when the curve is complete, in lamports: 420 SOL. */
export const GRADUATION_VALUATION = 420_000_000_000n;
/** How steep the curve is: a reserve counts thirteen times in the curve's product. */
export const STEEPNESS = 13n;
/** The lamports the curve has collected when it is complete. */
export const GRADUATION_QUOTE = 88_576_623_265n;
/** The creator's share of every fee: three tenths, rounded down. The platform gets the rest. */
export const CREATOR_SHARE = [3n, 10n] as const;
/** A market keeps one lamport it never pays out. */
export const DUST = 1n;
/** Prices are lamports per base unit, times this. */
export const PRICE_UNIT = 1_000_000_000_000n;
/** The fee a market may be created with, in hundredths of a percent: 2%, 3% or 4%. */
export const FEE_TIERS_BPS = [200, 300, 400] as const;
export type FeeTierBps = (typeof FEE_TIERS_BPS)[number];

export type Phase = 'curve' | 'pool';
export type Side = 'buy' | 'sell';

/** A market's state: its two reserves and the two fee ledgers, which are owed and not part of any price. */
export interface MarketState {
  /** Base units of the token the market holds. */
  readonly base: bigint;
  /** Lamports the market holds for its price. */
  readonly quote: bigint;
  /** Lamports of fees owed to the platform. */
  readonly platform: bigint;
  /** Lamports of fees owed to the creator. */
  readonly creator: bigint;
  readonly phase: Phase;
}

/** What the public is shown of a market: the valuation of the whole supply in lamports, rounded, as of a slot. */
export interface MarketView {
  readonly phase: Phase;
  readonly valuation: bigint;
}

/** What filling an order comes to. */
export interface Fill {
  /** What the order's maker is paid: base units for a buy, lamports for a sale. */
  readonly out: bigint;
  /** The fee, in lamports. */
  readonly fee: bigint;
  /** What of the order is given back: a buy that completes the curve takes no more than completes it. */
  readonly change: bigint;
  /** The creator's part of the fee. */
  readonly creatorPart: bigint;
  /** The price the order was filled at: the least limit a buy accepts, the greatest a sale accepts. */
  readonly price: bigint;
  /** Whether this fill completes the curve. */
  readonly graduates: boolean;
  /** The state after the fill. */
  readonly next: MarketState;
}

const U64 = (1n << 64n) - 1n;
const U128 = (1n << 128n) - 1n;
const fits = (v: bigint): boolean => v >= 0n && v <= U64;

/** The fee of an amount, rounded up. */
export function ceilFee(amount: bigint, bps: bigint): bigint {
  return (amount * bps + 9999n) / 10000n;
}

/**
 * The two sides of the product a state's price is taken from, and the factor
 * a reserve counts with: on the curve thirteen times the reserve plus a
 * constant, in the pool the reserve itself.
 */
export function sides(base: bigint, quote: bigint, phase: Phase): readonly [bigint, bigint, bigint] {
  return phase === 'curve' ? [STEEPNESS * base + SUPPLY, STEEPNESS * quote + GRADUATION_VALUATION, STEEPNESS] : [base, quote, 1n];
}

/** The least payment whose amount after the fee is exactly `need`, if there is one. */
export function grossFor(need: bigint, bps: bigint): bigint | null {
  const guess = (need * 10000n + (10000n - bps) - 1n) / (10000n - bps);
  if (!fits(guess) || guess + 3n > U64) return null;
  for (let g = guess > 3n ? guess - 3n : 0n; g <= guess + 3n; g++) if (g - ceilFee(g, bps) === need) return g;
  return null;
}

/**
 * The fill of an order that holds `amount` (lamports for a buy, base units
 * for a sale) against a state. `limit` is the order's limit price: the most a
 * buy pays, the least a sale takes; left out, the order has none.
 *
 * `null` where the rules refuse the fill: the limit, an output of nothing, a
 * reserve emptied, a number that does not fit.
 */
export function fill(state: MarketState, bps: bigint, side: Side, amount: bigint, limit?: bigint): Fill | null {
  const buy = side === 'buy';
  if (amount <= 0n || !fits(amount)) return null;
  const bound = limit ?? (buy ? U64 : 0n);
  const pool = state.phase === 'pool';
  const [x, y, steps] = sides(state.base, state.quote, state.phase);
  let out: bigint, fee: bigint, base: bigint, quote: bigint, change: bigint, used: bigint;
  if (buy) {
    used = amount;
    if (!pool && amount - ceilFee(amount, bps) >= GRADUATION_QUOTE - state.quote) {
      const g = grossFor(GRADUATION_QUOTE - state.quote, bps);
      if (g === null) return null;
      used = g;
    }
    if (used > amount) return null;
    fee = ceilFee(used, bps);
    const net = used - fee;
    if (net <= 0n) return null;
    const den = y + steps * net;
    if (!fits(den)) return null;
    const q = (x * net) / den;
    if (!fits(q)) return null;
    if (used * PRICE_UNIT > bound * q) return null;
    out = q;
    base = state.base - q;
    quote = state.quote + net;
    change = amount - used;
  } else {
    used = amount;
    const den = x + steps * amount;
    if (!fits(den)) return null;
    const q = (y * amount) / den;
    if (!fits(q)) return null;
    fee = ceilFee(q, bps);
    out = q - fee;
    if (out < 0n) return null;
    if (out * PRICE_UNIT < bound * amount) return null;
    base = state.base + amount;
    quote = state.quote - q;
    change = 0n;
  }
  if (base < 0n || quote < 0n || !fits(base) || !fits(quote)) return null;
  if (out === 0n || base === 0n || (pool && quote === 0n) || (!pool && quote > GRADUATION_QUOTE)) return null;
  const creatorPart = (fee * CREATOR_SHARE[0]) / CREATOR_SHARE[1];
  const graduates = buy && !pool && quote === GRADUATION_QUOTE;
  if (change > 0n && !graduates) return null;
  const platform = state.platform + (fee - creatorPart);
  const creator = state.creator + creatorPart;
  if (!fits(platform) || !fits(creator) || !fits(quote + platform + creator + DUST)) return null;
  const [nx, ny] = sides(base, quote, state.phase);
  if (nx * ny > U128 || nx * ny < x * y) return null;
  const price = buy ? (used * PRICE_UNIT + out - 1n) / out : (out * PRICE_UNIT) / amount;
  if (!fits(price)) return null;
  return { out, fee, change, creatorPart, price, graduates, next: { base, quote, platform, creator, phase: graduates ? 'pool' : state.phase } };
}

/** The state every market is opened in: the whole supply on the curve, nothing collected. */
export function openingState(): MarketState {
  return { base: SUPPLY, quote: 0n, platform: 0n, creator: 0n, phase: 'curve' };
}

/** What the whole supply is worth at a state's price, in lamports. */
export function valuationOf(state: MarketState): bigint {
  const [x, y] = sides(state.base, state.quote, state.phase);
  return x === 0n ? 0n : (y * SUPPLY) / x;
}

/** A valuation rounded down to so many digits. No digits: the valuation as it is. */
export function roundedDown(valuation: bigint, digits: number): bigint {
  if (digits <= 0) return valuation;
  let unit = 1n;
  while (valuation / unit >= 10n ** BigInt(digits)) unit *= 10n;
  return valuation - (valuation % unit);
}

/** The whole root of a number that is not negative. */
export function wholeRoot(n: bigint): bigint {
  if (n < 0n) throw new RangeError('no root of a negative number');
  if (n < 2n) return n;
  let x = 1n << BigInt((n.toString(2).length + 1) >> 1);
  for (;;) {
    const y = (x + n / x) >> 1n;
    if (y >= x) return x;
    x = y;
  }
}

/**
 * The state a view stands for. On the curve: the point of the curve's
 * product at which the price values the supply so. In the pool: the point of
 * the product the pool began with when the curve was complete. No fee ledger
 * is in it, and nothing of any trade: only the digits of the view.
 */
export function stateOfView(view: MarketView): MarketState {
  const product = (STEEPNESS + 1n) * SUPPLY * GRADUATION_VALUATION;
  const small = (v: bigint): bigint => (v > U64 ? U64 : v);
  if (view.phase === 'curve') {
    const root = wholeRoot(view.valuation * (STEEPNESS + 1n) * GRADUATION_VALUATION);
    const y = root > GRADUATION_VALUATION ? root : GRADUATION_VALUATION;
    const x0 = product / y;
    const x = x0 > SUPPLY ? x0 : SUPPLY;
    return { base: small((x - SUPPLY) / STEEPNESS), quote: small((y - GRADUATION_VALUATION) / STEEPNESS), platform: 0n, creator: 0n, phase: 'curve' };
  }
  const complete = STEEPNESS * GRADUATION_QUOTE + GRADUATION_VALUATION;
  const left0 = product / complete;
  const left = ((left0 > SUPPLY ? left0 : SUPPLY) - SUPPLY) / STEEPNESS;
  const pool = left * GRADUATION_QUOTE;
  const quote = wholeRoot((view.valuation * pool) / SUPPLY);
  const base = quote === 0n ? pool : pool / quote;
  return { base: small(base), quote: small(quote), platform: 0n, creator: 0n, phase: 'pool' };
}

/** A quote as the GHOST service gives it, or why it gives none. */
export type Quote =
  | { readonly quoted: true; readonly out: bigint; readonly fee: bigint; readonly price: bigint; readonly change: bigint; readonly graduates: boolean }
  | { readonly quoted: false; readonly why: 'not_fillable' | 'too_small' };

/**
 * What the service answers when it is asked for a quote and shows this view:
 * the fill of an order without a limit against the state the view stands
 * for. `leastFee` is the least fee the service works for, in lamports: an
 * order whose fill would pay less is left alone.
 */
export function quoteOfView(view: MarketView, bps: bigint, side: Side, amount: bigint, leastFee: bigint): Quote {
  const f = fill(stateOfView(view), bps, side, amount);
  if (f === null) return { quoted: false, why: 'not_fillable' };
  if (f.fee < leastFee) return { quoted: false, why: 'too_small' };
  return { quoted: true, out: f.out, fee: f.fee, price: f.price, change: f.change, graduates: f.graduates };
}

/**
 * How far along its curve a market is shown to be, from 0 to 1: the lamports
 * the curve of the view has collected, of those that complete it. 1 for a
 * pool. It is as coarse as the view.
 */
export function curveProgress(view: MarketView): number {
  if (view.phase === 'pool') return 1;
  const collected = stateOfView(view).quote;
  const parts = (collected * 10_000n) / GRADUATION_QUOTE;
  return Math.min(1, Number(parts) / 10_000);
}

/** The price of one whole token in lamports, for a token with so many decimals, as a view shows it. */
export function lamportsPerToken(view: MarketView, decimals: number): bigint {
  return (view.valuation * 10n ** BigInt(decimals)) / SUPPLY;
}
V62B_FILE_00
mkdir -p "$C/repo/shared/src/ghost-engine"
cat > "$C/repo/shared/src/ghost-engine/doors.ts" <<'V62B_FILE_01'
/**
 * The doors of the GHOST service, as a client sees them.
 *
 * The service that runs GHOST markets is a process with seven doors, asked
 * over HTTP with JSON. This file asks at them and reads what comes back, and
 * nothing else: it holds no key and builds no transaction.
 *
 * Two of the doors are for the public: `/market`, which shows what a market
 * is worth, in steps and rounded, and `/quote`, which says what an order
 * would get against what is shown. Three are for whoever takes part:
 * `/register` gives the service a shielded address to pay, `/opening` hands a
 * creator the instructions that open her market, `/claim` asks for a fee
 * ledger to be paid out. Two are for whoever runs the service and for nobody
 * else: `/status` and `/work`. Their answers move with every order and every
 * fill, so a page the public can reach must never pass them on.
 *
 * Every member of an answer is text, amounts too: an amount does not fit the
 * numbers of every language. This file turns them into `bigint` and refuses
 * an answer it does not know, member for member.
 */

import type { Phase, Side } from './profile.js';

/** A 32-byte value in lower-case hex, as the doors take a mint. */
export type Hex32 = string;

/** What the service says of itself. For whoever runs it. */
export interface ServiceStatus {
  /** Instructions of the pool and of GHOST it has read. */
  readonly read: bigint;
  /** Leaves of the pool's tree it has followed. */
  readonly leaves: bigint;
  /** Markets it knows, and those of them it runs. */
  readonly markets: bigint;
  readonly open: bigint;
  /** Orders it holds, and orders it cannot read yet because nobody gave it their address. */
  readonly orders: bigint;
  readonly unread: bigint;
  /** Shielded addresses it was given. */
  readonly addresses: bigint;
  /** Fee ledgers it was asked to pay and has not paid yet. */
  readonly asked: bigint;
  /** Orders it has set aside for good. */
  readonly setAside: bigint;
  /** Proofs for the pool it has made in this life. */
  readonly poolProofs: bigint;
  /** Lamports its wallet holds: what it pays its deliveries from. */
  readonly wallet: bigint;
}

/** What the public is shown of a market, or why nothing is shown. */
export type MarketAnswer =
  | { readonly shown: true; readonly slot: bigint; readonly phase: Phase; readonly valuation: bigint }
  | { readonly shown: false; readonly why: 'no_such_market' | 'not_open' };

/** What an order would get against what is shown, or why the service says nothing. */
export type QuoteAnswer =
  | { readonly quoted: true; readonly out: bigint; readonly fee: bigint; readonly price: bigint; readonly change: bigint; readonly graduates: boolean }
  | { readonly quoted: false; readonly why: 'not_a_question' | 'not_open' | 'not_fillable' | 'too_small' };

/** A shielded address was taken, with the orders the service could read at once because of it; or it is none. */
export type RegisterAnswer = { readonly registered: true; readonly ordersRead: bigint } | { readonly registered: false };

/** What became of asking for a fee ledger to be paid. */
export type ClaimAnswer = 'queued' | 'asked_before' | 'no_such_ledger' | 'no_such_market';

/** One account an instruction names. */
export interface DoorAccount {
  readonly key: Hex32;
  readonly signer: boolean;
  readonly writable: boolean;
}
/** One instruction as the service hands it out: for its creator to sign and send. */
export interface DoorInstruction {
  readonly program: Hex32;
  /** The instruction's data, in hex. */
  readonly data: string;
  readonly accounts: readonly DoorAccount[];
}
/** The instructions that open a market, or why there are none yet. */
export type OpeningAnswer = { readonly ready: true; readonly instructions: readonly DoorInstruction[] } | { readonly ready: false; readonly why: string };

/** The door did not answer as a door of the service does. `status` is the HTTP status, 0 if there was none. */
export class DoorError extends Error {
  constructor(
    readonly door: string,
    readonly status: number,
    readonly said: string,
    message: string,
  ) {
    super(message);
    this.name = 'DoorError';
  }
}

/** How to reach a service. */
export interface DoorsOptions {
  /** Where its door is, as `http://host:port`. It listens on its own machine: put what asks it beside it. */
  readonly baseUrl: string;
  /** What asks: `fetch` by default. */
  readonly fetch?: typeof fetch;
  /** How long to wait for an answer, in milliseconds. 10 seconds by default. */
  readonly timeoutMs?: number;
}

export interface GhostDoors {
  /** For whoever runs the service. */
  status(): Promise<ServiceStatus>;
  market(mint: Hex32): Promise<MarketAnswer>;
  quote(mint: Hex32, side: Side, amount: bigint): Promise<QuoteAnswer>;
  register(address: string): Promise<RegisterAnswer>;
  claim(mint: Hex32, ledger: 'creator' | 'platform'): Promise<ClaimAnswer>;
  opening(mint: Hex32): Promise<OpeningAnswer>;
  /** For whoever runs the service: asks it for a turn, and says what the turn came to. */
  work(): Promise<string>;
}

type Members = Readonly<Record<string, unknown>>;

const HEX32 = /^[0-9a-f]{64}$/;
const NUMBER = /^(0|[1-9][0-9]*)$/;

/** Whether a string is 32 bytes in lower-case hex. */
export function isHex32(value: string): value is Hex32 {
  return HEX32.test(value);
}

function refuse(door: string, status: number, said: string, why: string): never {
  throw new DoorError(door, status, said, `${door}: ${why}`);
}

/** The members of an answer, which must be exactly these, each a text. */
function texts(door: string, status: number, said: string, o: Members, names: readonly string[]): Record<string, string> {
  const have = Object.keys(o).filter((k) => k !== 'said');
  if (have.length !== names.length || !names.every((n) => typeof o[n] === 'string')) {
    refuse(door, status, said, `an answer ${said} with other members than ${names.join(', ') || 'none'}: ${have.join(', ') || 'none'}`);
  }
  return Object.fromEntries(names.map((n) => [n, o[n] as string]));
}

function amount(door: string, said: string, name: string, text: string): bigint {
  if (!NUMBER.test(text)) refuse(door, 200, said, `the member ${name} of an answer ${said} is no amount`);
  return BigInt(text);
}

function oneOf<T extends string>(door: string, said: string, text: string, among: readonly T[]): T {
  if (!(among as readonly string[]).includes(text)) refuse(door, 200, said, `an answer ${said} that says ${JSON.stringify(text.slice(0, 80))}`);
  return text as T;
}

/** Reads the answer to `/status`. */
export function readStatus(o: Members): ServiceStatus {
  const said = String(o['said']);
  if (said !== 'STATUS') refuse('/status', 200, said, `answered ${said}`);
  const t = texts('/status', 200, said, o, ['read', 'leaves', 'markets', 'open', 'orders', 'unread', 'addresses', 'asked', 'set_aside', 'pool_proofs', 'wallet']);
  const n = (name: string): bigint => amount('/status', said, name, t[name] as string);
  return {
    read: n('read'), leaves: n('leaves'), markets: n('markets'), open: n('open'), orders: n('orders'), unread: n('unread'),
    addresses: n('addresses'), asked: n('asked'), setAside: n('set_aside'), poolProofs: n('pool_proofs'), wallet: n('wallet'),
  };
}

/** Reads the answer to `/market`. */
export function readMarket(o: Members): MarketAnswer {
  const said = String(o['said']);
  if (said === 'MARKET') {
    const t = texts('/market', 200, said, o, ['slot', 'phase', 'valuation']);
    return {
      shown: true,
      slot: amount('/market', said, 'slot', t['slot'] as string),
      phase: oneOf('/market', said, t['phase'] as string, ['curve', 'pool'] as const),
      valuation: amount('/market', said, 'valuation', t['valuation'] as string),
    };
  }
  if (said === 'NO-MARKET') {
    const t = texts('/market', 200, said, o, ['why']);
    return { shown: false, why: oneOf('/market', said, t['why'] as string, ['no_such_market', 'not_open'] as const) };
  }
  return refuse('/market', 200, said, `answered ${said}`);
}

/** Reads the answer to `/quote`. */
export function readQuote(o: Members): QuoteAnswer {
  const said = String(o['said']);
  if (said === 'QUOTE') {
    const t = texts('/quote', 200, said, o, ['out', 'fee', 'price', 'change', 'graduates']);
    const n = (name: string): bigint => amount('/quote', said, name, t[name] as string);
    return { quoted: true, out: n('out'), fee: n('fee'), price: n('price'), change: n('change'), graduates: oneOf('/quote', said, t['graduates'] as string, ['0', '1'] as const) === '1' };
  }
  if (said === 'NO-QUOTE') {
    const t = texts('/quote', 200, said, o, ['why']);
    return { quoted: false, why: oneOf('/quote', said, t['why'] as string, ['not_a_question', 'not_open', 'not_fillable', 'too_small'] as const) };
  }
  return refuse('/quote', 200, said, `answered ${said}`);
}

/** Reads the answer to `/register`. */
export function readRegister(o: Members): RegisterAnswer {
  const said = String(o['said']);
  if (said === 'REGISTERED') {
    const t = texts('/register', 200, said, o, ['orders_read']);
    return { registered: true, ordersRead: amount('/register', said, 'orders_read', t['orders_read'] as string) };
  }
  if (said === 'NOT-AN-ADDRESS') {
    texts('/register', 200, said, o, []);
    return { registered: false };
  }
  return refuse('/register', 200, said, `answered ${said}`);
}

/** Reads the answer to `/claim`. */
export function readClaim(o: Members): ClaimAnswer {
  const said = String(o['said']);
  const known: Readonly<Record<string, ClaimAnswer>> = { QUEUED: 'queued', 'ASKED-BEFORE': 'asked_before', 'NO-SUCH-LEDGER': 'no_such_ledger', 'NO-SUCH-MARKET': 'no_such_market' };
  const answer = known[said];
  if (answer === undefined) return refuse('/claim', 200, said, `answered ${said}`);
  texts('/claim', 200, said, o, []);
  return answer;
}

/** Reads the answer to `/opening`. */
export function readOpening(o: Members): OpeningAnswer {
  const said = String(o['said']);
  if (said === 'NOT-READY') {
    const t = texts('/opening', 200, said, o, ['why']);
    return { ready: false, why: t['why'] as string };
  }
  if (said !== 'OPENING') return refuse('/opening', 200, said, `answered ${said}`);
  const list = o['instructions'];
  if (Object.keys(o).length !== 2 || !Array.isArray(list) || list.length === 0) return refuse('/opening', 200, said, 'an opening without its instructions');
  const hex = (v: unknown, what: string): string => {
    if (typeof v !== 'string' || v.length % 2 !== 0 || !/^[0-9a-f]*$/.test(v)) refuse('/opening', 200, said, `${what} that is no hex`);
    return v as string;
  };
  const key = (v: unknown, what: string): Hex32 => {
    const h = hex(v, what);
    if (h.length !== 64) refuse('/opening', 200, said, `${what} that is not 32 bytes`);
    return h;
  };
  const instructions = list.map((raw: unknown): DoorInstruction => {
    const ix = raw as Members;
    if (typeof raw !== 'object' || raw === null || Object.keys(ix).length !== 3 || !Array.isArray(ix['accounts'])) refuse('/opening', 200, said, 'an instruction that is not a program, its data and its accounts');
    const accounts = (ix['accounts'] as unknown[]).map((a: unknown): DoorAccount => {
      const m = a as Members;
      if (typeof a !== 'object' || a === null || Object.keys(m).length !== 3 || typeof m['signer'] !== 'boolean' || typeof m['writable'] !== 'boolean') refuse('/opening', 200, said, 'an account that is not a key and two flags');
      return { key: key(m['key'], 'the key of an account'), signer: m['signer'] as boolean, writable: m['writable'] as boolean };
    });
    return { program: key(ix['program'], 'a program'), data: hex(ix['data'], 'the data of an instruction'), accounts };
  });
  return { ready: true, instructions };
}

/** Reads the answer to `/work`. */
export function readWork(o: Members): string {
  const said = String(o['said']);
  if (said !== 'WORKED') return refuse('/work', 200, said, `answered ${said}`);
  return texts('/work', 200, said, o, ['turn'])['turn'] as string;
}

/** The question for each door, as it is sent: the way of asking, the door, and the body, if it has one. */
export const QUESTIONS = Object.freeze({
  status: (): readonly ['GET', '/status', undefined] => ['GET', '/status', undefined],
  market: (mint: Hex32): readonly ['POST', '/market', string] => ['POST', '/market', JSON.stringify({ market: mint })],
  quote: (mint: Hex32, side: Side, amountOf: bigint): readonly ['POST', '/quote', string] => ['POST', '/quote', JSON.stringify({ market: mint, side, amount: amountOf.toString() })],
  register: (address: string): readonly ['POST', '/register', string] => ['POST', '/register', JSON.stringify({ address })],
  claim: (mint: Hex32, ledger: 'creator' | 'platform'): readonly ['POST', '/claim', string] => ['POST', '/claim', JSON.stringify({ market: mint, ledger })],
  opening: (mint: Hex32): readonly ['POST', '/opening', string] => ['POST', '/opening', JSON.stringify({ market: mint })],
  work: (): readonly ['POST', '/work', string] => ['POST', '/work', '{}'],
});

/** A client for the doors of one service. */
export function ghostDoors(options: DoorsOptions): GhostDoors {
  const base = options.baseUrl.replace(/\/+$/, '');
  if (!/^https?:\/\/[^/]+$/.test(base)) throw new TypeError('the service is reached at http://host:port, with nothing after it');
  const ask = options.fetch ?? fetch;
  const wait = options.timeoutMs ?? 10_000;

  async function at(question: readonly [string, string, string | undefined]): Promise<Members> {
    const [method, door, body] = question;
    let response: Response;
    try {
      response = await ask(`${base}${door}`, {
        method,
        ...(body === undefined ? {} : { body, headers: { 'content-type': 'application/json' } }),
        signal: AbortSignal.timeout(wait),
      });
    } catch (cause) {
      throw new DoorError(door, 0, '', `${door}: the service did not answer (${cause instanceof Error ? cause.name : 'no answer'})`);
    }
    let answer: unknown;
    try {
      answer = JSON.parse(await response.text());
    } catch {
      return refuse(door, response.status, '', 'an answer that is no JSON');
    }
    if (typeof answer !== 'object' || answer === null || Array.isArray(answer) || typeof (answer as Members)['said'] !== 'string') return refuse(door, response.status, '', 'an answer without its word');
    const o = answer as Members;
    // What is no question is answered by the door alone, with a status that is not 200 and one word.
    if (response.status !== 200) return refuse(door, response.status, String(o['said']), `the door says ${String(o['said'])} (${response.status})`);
    return o;
  }

  return {
    status: async () => readStatus(await at(QUESTIONS.status())),
    market: async (mint) => readMarket(await at(QUESTIONS.market(mint))),
    quote: async (mint, side, amountOf) => readQuote(await at(QUESTIONS.quote(mint, side, amountOf))),
    register: async (address) => readRegister(await at(QUESTIONS.register(address))),
    claim: async (mint, ledger) => readClaim(await at(QUESTIONS.claim(mint, ledger))),
    opening: async (mint) => readOpening(await at(QUESTIONS.opening(mint))),
    work: async () => readWork(await at(QUESTIONS.work())),
  };
}
V62B_FILE_01
mkdir -p "$C/repo/shared/src/ghost-engine"
cat > "$C/repo/shared/src/ghost-engine/order.ts" <<'V62B_FILE_02'
/**
 * An order for a GHOST market, as a wallet makes one.
 *
 * A GHOST market has no order book anybody can read. An order is a note in
 * the shielded pool, owned by the market's address, which carries its terms:
 * the side, a limit price, the last slot it may be filled in, and the
 * shielded address to pay. The GHOST service reads the note with its viewing
 * key, fills it by the rules of the launch profile, and pays that address in
 * the same transaction. An order that is not filled by its last slot is paid
 * back to the address it names: the service does that by itself when it has
 * nothing else to do, and its maker can build that transaction too.
 *
 * This file builds the one kind of order a public wallet can make by itself:
 * a deposit. Its maker and its amount are public, like any deposit into the
 * pool; its limit, its last slot and the address it pays are not. The other
 * kind, an order paid from shielded notes, needs a proof of the pool and is
 * not built here.
 *
 * Nothing here signs or sends. What comes out is the data of an instruction
 * and what its maker has to keep.
 */

import { type Address, getAddressEncoder, getProgramDerivedAddress } from '@solana/kit';
// The SDK keeps three things this file needs among its internals: the codec of a deposit into a ring, the hash of
// bytes as the pool's circuits take it, and the nullifier key that is nobody's. The SDK is pinned to one version,
// and tests/ghost-engine-order.test.ts holds what this file builds against what a run of the engine sent.
import { ZERO_NULLIFIER_PK, encodeRingDepositInstructionData, hashBytes } from '@heliuslabs/spr/internal';
import { type Bytes32, ShieldedAddress, type ViewingKey, X25519PublicKey, bytes16, bytes32, poseidon } from '@heliuslabs/spr/keypair';
import { ownerUtxoHash } from '@heliuslabs/spr/transaction';
import type { Side } from './profile.js';

/**
 * The key of one deposit's body. It encrypts the body to the service, and its
 * public half travels with the deposit, so that the service can open the body
 * and whoever made the deposit can find it again.
 */
export type DepositKey = Pick<ViewingKey, 'publicKey' | 'encryptRingDeposit'>;

/**
 * Whoever can make the key of a deposit from 32 bytes that tell the deposit
 * from every other: a wallet's viewing key. A shielded keypair is one. A
 * wallet whose keys are derived from a signature, as a wallet extension's
 * are, answers with keys it derived beforehand (`flows.ts`).
 */
export interface DepositKeys {
  transactionViewingKey(context: Bytes32): DepositKey;
}

/** The 25 bytes of an order's terms. */
export const TERMS_BYTES = 25;
/** The 99 bytes of a shielded address. */
export const ADDRESS_BYTES = 99;
/** What an order note commits to begins with this number, so that it is the hash of an order and of nothing else. */
export const ORDER_DOMAIN = 0x47484f53544f5244n;
/** The seed of a market's address: a program address of GHOST for the market's mint. */
const MARKET_SEED = new TextEncoder().encode('ghost-v49-market');
/** The first byte of the GHOST program's deposit instruction, and the pool's own byte for a deposit into a ring. */
const GHOST_DEPOSIT = 2;
const POOL_RING_DEPOSIT = 18;

const U64 = (1n << 64n) - 1n;

/** The terms of an order. */
export interface OrderTerms {
  readonly side: Side;
  /**
   * The limit price, in lamports per base unit times a million million: the
   * most a buy pays, the least a sale takes. See `PRICE_UNIT`.
   */
  readonly limit: bigint;
  /** The last slot the order may be filled in. After it, its maker can have it paid back. */
  readonly lastSlot: bigint;
  /** A number that tells this order from another with the same terms. Drawn at random. */
  readonly nonce: bigint;
  /** The shielded address a fill, or a refund, is paid to. */
  readonly pay: ShieldedAddress;
}

/** A market's address in the pool, for whoever sends it something. */
export interface MarketAddress {
  /** The market's mint. */
  readonly mint: Uint8Array;
  /** The market's account: a program address of GHOST. */
  readonly account: Address;
  /** The shielded address that owns the market's notes. What is sent to it is encrypted to the service's viewing key. */
  readonly shielded: ShieldedAddress;
}

function fixed(n: bigint, bytes: number, littleEndian: boolean): Uint8Array {
  if (n < 0n || n >= 1n << BigInt(8 * bytes)) throw new RangeError('a number that does not fit');
  const out = new Uint8Array(bytes);
  let v = n;
  for (let i = 0; i < bytes; i++) {
    out[littleEndian ? i : bytes - 1 - i] = Number(v & 0xffn);
    v >>= 8n;
  }
  return out;
}
const element = (n: bigint): Uint8Array => fixed(n, 32, false);
const sideByte = (side: Side): number => (side === 'buy' ? 1 : 2);

/**
 * The address of the market of a mint, under a GHOST program, read by a
 * service. A market's nullifier key is a public constant, nobody's: only the
 * GHOST program can authorize spending a market's notes. `service` is the viewing key of the service that runs the
 * program's markets: 33 bytes. It is public, and it has to be the right one:
 * an order sent to another key is an order no service can read.
 */
export async function marketAddress(program: Address, mint: Address, service: Uint8Array): Promise<MarketAddress> {
  const encode = getAddressEncoder();
  const mintBytes = new Uint8Array(encode.encode(mint));
  const [account] = await getProgramDerivedAddress({ programAddress: program, seeds: [MARKET_SEED, mintBytes] });
  const shielded = ShieldedAddress.forPda({ pda: account, nullifierPublicKey: ZERO_NULLIFIER_PK, viewingPublicKey: X25519PublicKey.fromBytes(service) });
  return { mint: mintBytes, account, shielded };
}

/** The 25 bytes of the terms as an order note carries them: the side, then limit, last slot and nonce, little-endian. */
export function termsBytes(order: OrderTerms): Uint8Array {
  const out = new Uint8Array(TERMS_BYTES);
  out[0] = sideByte(order.side);
  out.set(fixed(order.limit, 8, true), 1);
  out.set(fixed(order.lastSlot, 8, true), 9);
  out.set(fixed(order.nonce, 8, true), 17);
  return out;
}

/** The terms read back from their 25 bytes, for an address to pay. `null` for bytes that are no terms. */
export function readTerms(bytes: Uint8Array, pay: ShieldedAddress): OrderTerms | null {
  if (bytes.length !== TERMS_BYTES || (bytes[0] !== 1 && bytes[0] !== 2)) return null;
  const n = (at: number): bigint => bytes.subarray(at, at + 8).reduceRight((v, b) => (v << 8n) | BigInt(b), 0n);
  return { side: bytes[0] === 1 ? 'buy' : 'sell', limit: n(1), lastSlot: n(9), nonce: n(17), pay };
}

/**
 * What an order note commits to: the terms and the address to pay, hashed as
 * the market's proof relation hashes them. The address counts with its two
 * halves, as the pool hashes a shielded address: its owner and its viewing key.
 */
export function orderHash(order: OrderTerms): Uint8Array {
  const address = poseidon([order.pay.ownerHash(), hashBytes(order.pay.viewingPublicKey.toBytes())]);
  return poseidon([element(ORDER_DOMAIN), element(BigInt(sideByte(order.side))), element(order.limit), element(order.lastSlot), element(order.nonce), address]);
}

/**
 * The body of a public order, which only the service can open: the blinding
 * its maker drew, the terms, and the address to pay.
 */
export function orderBody(blinding: Uint8Array, order: OrderTerms): Uint8Array {
  if (blinding.length !== 32) throw new RangeError('a blinding is 32 bytes');
  const out = new Uint8Array(32 + TERMS_BYTES + ADDRESS_BYTES);
  out.set(blinding, 0);
  out.set(termsBytes(order), 32);
  out.set(order.pay.toBytes(), 32 + TERMS_BYTES);
  return out;
}

/** What a public order is made from. */
export interface PublicOrder {
  readonly market: MarketAddress;
  readonly terms: OrderTerms;
  /** What the order holds: lamports. A public order is a buy; what it buys is paid to `terms.pay` as a shielded note. */
  readonly lamports: bigint;
  /** The blinding of the order note: 32 bytes, the first of them zero, drawn at random and used once. */
  readonly blinding: Uint8Array;
  /** Sixteen bytes drawn at random and used once. */
  readonly salt: Uint8Array;
  /** 32 bytes the note is found by. Drawn at random: nothing reads it. */
  readonly viewTag: Uint8Array;
}

/** A public order, built. */
export interface BuiltPublicOrder {
  /** The data of the GHOST program's deposit instruction. Its accounts are the pool's accounts for a deposit into a ring. */
  readonly data: Uint8Array;
  /** What the order note commits to. Its maker needs it to find the note, and to have the order paid back. */
  readonly orderHash: Uint8Array;
  /** The hidden owner of the note, as the deposit publishes it. */
  readonly ownerUtxoHash: Uint8Array;
}

/**
 * The data of the instruction that makes a public order. `maker` is the
 * viewing key of whoever makes it, or her shielded keypair: the body is
 * encrypted under a key of this deposit alone, which the maker derives from
 * her own viewing key and the order's hash, so she can open it again and
 * nobody else but the service can.
 */
export function publicOrder(maker: DepositKeys, order: PublicOrder): BuiltPublicOrder {
  if (order.terms.side !== 'buy') throw new RangeError('a public order is a buy: it holds lamports');
  if (order.lamports <= 0n || order.lamports > U64) throw new RangeError('an order holds an amount');
  if (order.blinding.length !== 32 || order.blinding[0] !== 0) throw new RangeError('a blinding is 32 bytes, the first of them zero');
  if (order.salt.length !== 16 || order.viewTag.length !== 32) throw new RangeError('a salt is 16 bytes and a view tag 32');
  const commitment = orderHash(order.terms);
  const commitment32 = bytes32(commitment);
  const owner = ownerUtxoHash(order.market.shielded.ownerHash(), bytes32(order.blinding));
  const key = maker.transactionViewingKey(commitment32);
  const salt = bytes16(order.salt);
  const ciphertext = key.encryptRingDeposit(order.market.shielded.viewingPublicKey, orderBody(order.blinding, order.terms), salt);
  const pool = encodeRingDepositInstructionData({
    assets: [{ kind: 'sol' }],
    deposits: [{ assetIndex: 0, viewTag: bytes32(order.viewTag), ownerUtxoHash: owner, amount: order.lamports, ringDataHash: commitment32, encrypted: { txViewingPublicKey: key.publicKey().toBytes(), salt, ciphertext } }],
  });
  const data = new Uint8Array(2 + pool.length);
  data[0] = GHOST_DEPOSIT;
  data[1] = POOL_RING_DEPOSIT;
  data.set(pool, 2);
  return { data, orderHash: commitment, ownerUtxoHash: owner };
}

/**
 * The ring of a GHOST program as a note carries it, and as a market's state
 * commits to it.
 */
export function ringElement(program: Address): Uint8Array {
  return hashBytes(new Uint8Array(getAddressEncoder().encode(program)));
}

/**
 * The note a deposit into the ring makes, from what the deposit publishes:
 * the asset (32 zero bytes for SOL, the mint for a token), the amount, what
 * its ring data commits to (32 zero bytes for none) and its hidden owner.
 * Anybody can compute it; nobody learns the owner from it.
 */
export function depositNoteHash(ring: Uint8Array, asset: Uint8Array, amount: bigint, ringDataHash: Uint8Array, owner: Uint8Array): Uint8Array {
  return poseidon([element(3n), element(0n), hashBytes(asset), element(amount), new Uint8Array(32), poseidon([ringDataHash, ring]), owner]);
}

/** The asset of SOL in a note: 32 zero bytes. */
export const SOL_ASSET: Uint8Array = new Uint8Array(32);

/**
 * The commitment of the note a public order makes: what the pool appends to
 * its tree for the order. Its maker makes it again from what she kept of the
 * order, the lamports, the terms and the blinding, and with it the tags the
 * service publishes what it pays the order under (`fate.ts`).
 */
export function publicOrderNote(program: Address, order: Pick<PublicOrder, 'market' | 'terms' | 'lamports' | 'blinding'>): Uint8Array {
  if (order.blinding.length !== 32 || order.blinding[0] !== 0) throw new RangeError('a blinding is 32 bytes, the first of them zero');
  if (order.lamports <= 0n || order.lamports > U64) throw new RangeError('an order holds an amount');
  return depositNoteHash(ringElement(program), SOL_ASSET, order.lamports, orderHash(order.terms), ownerUtxoHash(order.market.shielded.ownerHash(), bytes32(order.blinding)));
}

/** What a market is, for its proofs: its address, its mint, its ring, its fee, and the two owners its fees are paid to. */
export interface MarketConfig {
  readonly market: MarketAddress;
  /** The ring of the GHOST program: `ringElement(program)`. */
  readonly ring: Uint8Array;
  readonly bps: number;
  /** The owner hash of the creator's shielded address: where her share of the fees is paid. */
  readonly creatorOwnerHash: Uint8Array;
  /** The owner hash the program pays the platform's share to. A constant of the program. */
  readonly platformOwnerHash: Uint8Array;
}

const CONFIG_DOMAIN = 0x47484f53544d4b43n;
const STATE_DOMAIN = 0x47484f53544d4b53n;

/** The two halves of 32 bytes as the proofs take them: sixteen bytes each, little-endian. */
function limbs(bytes: Uint8Array): [Uint8Array, Uint8Array] {
  const half = (part: Uint8Array): Uint8Array => element(part.reduceRight((v, b) => (v << 8n) | BigInt(b), 0n));
  return [half(bytes.subarray(0, 16)), half(bytes.subarray(16, 32))];
}

/**
 * What a market's account holds before anything is deposited: the hash of a
 * state with nothing in it. Anybody who knows the config can name it.
 */
export function firstStateHash(config: MarketConfig): Uint8Array {
  const account = new Uint8Array(getAddressEncoder().encode(config.market.account));
  const configHash = poseidon([element(CONFIG_DOMAIN), ...limbs(account), ...limbs(config.market.mint), config.ring, element(BigInt(config.bps)), config.creatorOwnerHash, config.platformOwnerHash]);
  const nothing = element(0n);
  return poseidon([element(STATE_DOMAIN), configHash, nothing, nothing, nothing, nothing, nothing, nothing, nothing, nothing]);
}

/** What a market is created with. */
export interface MarketCreation {
  readonly config: MarketConfig;
  /**
   * The two notes its creator deposits for it, in this order: the whole
   * supply of the token, and one lamport. Each is `depositNoteHash` of what
   * she will deposit.
   */
  readonly notes: readonly [Uint8Array, Uint8Array];
  readonly name: string;
  readonly symbol: string;
  /** Where the token's description is. May be empty. */
  readonly link: string;
}

/**
 * The data of the instruction that creates a market. Its accounts: the
 * market, its creator (who signs and pays), the mint, the token program, the
 * system program. The fee cannot be changed afterwards, and neither can the
 * owner the creator's share is paid to.
 */
export function createMarketData(creation: MarketCreation): Uint8Array {
  const { config } = creation;
  if (![200, 300, 400].includes(config.bps)) throw new RangeError('a market is created with a fee of 2, 3 or 4 percent');
  const text = new TextEncoder();
  const [name, symbol, link] = [text.encode(creation.name), text.encode(creation.symbol), text.encode(creation.link)];
  if (name.length > 255 || symbol.length > 255 || link.length > 255) throw new RangeError('a name, a symbol and a link are 255 bytes at most');
  for (const part of [config.creatorOwnerHash, config.platformOwnerHash, creation.notes[0], creation.notes[1]]) if (part.length !== 32) throw new RangeError('32 bytes each');
  // The program takes every hash with its last byte first.
  const turned = (bytes: Uint8Array): Uint8Array => Uint8Array.from(bytes).reverse();
  const out = new Uint8Array(1 + 2 + 4 * 32 + 3 + name.length + symbol.length + link.length);
  let at = 0;
  const put = (bytes: Uint8Array): void => {
    out.set(bytes, at);
    at += bytes.length;
  };
  put(Uint8Array.of(4));
  put(fixed(BigInt(config.bps), 2, true));
  put(turned(config.creatorOwnerHash));
  put(turned(firstStateHash(config)));
  put(turned(creation.notes[0]));
  put(turned(creation.notes[1]));
  put(Uint8Array.of(name.length, symbol.length, link.length));
  put(name);
  put(symbol);
  put(link);
  return out;
}

/** One of the two notes a market is created for, as its creator deposits it. */
export interface CreationNote {
  /** The blinding of the note: 32 bytes, the first of them zero, drawn at random and used once. */
  readonly blinding: Uint8Array;
  /** 32 bytes drawn at random and used once: the key of this entry's body is derived from them. */
  readonly context: Uint8Array;
  /** Sixteen bytes drawn at random and used once. */
  readonly salt: Uint8Array;
  /** 32 bytes drawn at random: nothing reads them. */
  readonly viewTag: Uint8Array;
}

/**
 * The data of the instruction with which a creator deposits the two notes
 * her market is created for: the whole supply of the token, and one lamport.
 * The body of each is its blinding, for the service alone: with it the
 * service can prove the opening, and the creator never holds a key of the
 * market. `splInterfaceBump` is the bump of the pool's account for the
 * token, as the pool's address helpers give it.
 */
export function creationDeposit(creator: DepositKeys, market: MarketAddress, supply: bigint, splInterfaceBump: number, notes: readonly [CreationNote, CreationNote]): Uint8Array {
  const entry = (note: CreationNote, assetIndex: number, amountOf: bigint) => {
    if (note.blinding.length !== 32 || note.blinding[0] !== 0) throw new RangeError('a blinding is 32 bytes, the first of them zero');
    const key = creator.transactionViewingKey(bytes32(note.context));
    const salt = bytes16(note.salt);
    return {
      assetIndex,
      viewTag: bytes32(note.viewTag),
      ownerUtxoHash: ownerUtxoHash(market.shielded.ownerHash(), bytes32(note.blinding)),
      amount: amountOf,
      ringDataHash: bytes32(new Uint8Array(32)),
      encrypted: { txViewingPublicKey: key.publicKey().toBytes(), salt, ciphertext: key.encryptRingDeposit(market.shielded.viewingPublicKey, note.blinding, salt) },
    };
  };
  const pool = encodeRingDepositInstructionData({ assets: [{ kind: 'sol' }, { kind: 'spl', splInterfaceBump }], deposits: [entry(notes[0], 1, supply), entry(notes[1], 0, 1n)] });
  const data = new Uint8Array(2 + pool.length);
  data[0] = GHOST_DEPOSIT;
  data[1] = POOL_RING_DEPOSIT;
  data.set(pool, 2);
  return data;
}
V62B_FILE_02
mkdir -p "$C/repo/shared/src/ghost-engine"
cat > "$C/repo/shared/src/ghost-engine/instructions.ts" <<'V62B_FILE_03'
/**
 * The instructions a wallet sends to the GHOST program, whole: the program,
 * every account in the order the program reads them, and the data. And the
 * transaction each travels in: version 1, one instruction, signed by the one
 * wallet that pays for it.
 *
 * `order.ts` builds the data. This file adds the accounts and the envelope,
 * so that what leaves it can be signed and sent as it is.
 *
 * Nothing here needs a proof. What needs one is not in this file: an order
 * made from shielded notes, a sale, a refund.
 *
 * The accounts of a deposit are the pool's accounts for a deposit into a
 * ring, as the pool's SDK lists them: this file asks the SDK and does not
 * repeat its list. Three things it uses for that (`depositAccounts`,
 * `depositLayout`, `ringAuthAddress`) come from the SDK's `internal` module,
 * which may change without notice: the SDK is pinned to one exact version,
 * and the tests that hold every account against a run of the engine fail if
 * any of them moves.
 */
import { AccountRole, type AccountMeta, type Address, type Instruction, type Transaction, getAddressDecoder } from '@solana/kit';
import { getAssociatedTokenAddress, getTreeAddress } from '@heliuslabs/spr/addresses';
import { DepositAsset } from '@heliuslabs/spr/instructions';
import { depositAccounts, depositLayout, ringAuthAddress } from '@heliuslabs/spr/internal';
import { type ShieldedAddress, bytes32 } from '@heliuslabs/spr/keypair';
import { ownerUtxoHash } from '@heliuslabs/spr/transaction';
import { type Lifetime, composeV1, priorityFeeFor } from '../tx.js';
import type { DoorInstruction } from './doors.js';
import {
  type BuiltPublicOrder, type CreationNote, type DepositKeys, type MarketAddress, type MarketCreation, type PublicOrder,
  SOL_ASSET, createMarketData, creationDeposit, depositNoteHash, marketAddress, publicOrder, ringElement,
} from './order.js';
import { type FeeTierBps, SUPPLY } from './profile.js';

/** The token program a market's mint belongs to: the first one. A mint of Token-2022 is not a market's mint. */
export const TOKEN_PROGRAM = 'TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA' as Address;
export const SYSTEM_PROGRAM = '11111111111111111111111111111111' as Address;
/** The tree of the pool the engine's markets use: its first. */
export const POOL_TREE = 0;

/**
 * The compute units a transaction asks for, by the one instruction it
 * carries. They are what the engine's runs ask for: what was measured with
 * the released pool program, with room above it, since the units an
 * instruction takes vary with the addresses it derives.
 */
export const COMPUTE_UNITS = {
  /** A deposit into the ring: a public order, or the two notes of a creation. Measured: about 44,000. */
  deposit: 200_000,
  /** The creation of a market. Measured: about 25,000. */
  createMarket: 60_000,
  /** The opening of a market: an instruction of the service, with its proof. Measured: about 380,000. */
  opening: 500_000,
  /** The mint of a launch, its whole supply and the creator's account for it: four instructions. See `mint.ts`. */
  mint: 50_000,
  /** The pool's own account for a token: one instruction of the pool. With the mint, measured: about 23,000. See `mint.ts`. */
  poolAccount: 50_000,
  /** A transaction of the pool a wallet makes of its own note, with its proof: an order made of a note. Measured: about 207,000. */
  ownNotes: 280_000,
  /** The same with lamports leaving the pool: the pool moves them on top of what an order takes. */
  exit: 320_000,
} as const;

const role = (signer: boolean, writable: boolean): AccountRole =>
  signer ? (writable ? AccountRole.WRITABLE_SIGNER : AccountRole.READONLY_SIGNER) : writable ? AccountRole.WRITABLE : AccountRole.READONLY;

/** The accounts of a deposit into the ring of a GHOST program, and the bumps of the pool's accounts for its tokens. */
async function ringDepositAccounts(program: Address, depositor: Address, assets: readonly DepositAsset[]): Promise<{ accounts: AccountMeta[]; splInterfaceBumps: number[] }> {
  const layout = depositLayout(assets.map((asset) => ({ asset })));
  const listed = await depositAccounts(getTreeAddress(POOL_TREE), depositor, layout, await ringAuthAddress(program));
  // The pool's SDK may hand out a signer for the depositor. An instruction of this file names addresses only.
  return { accounts: listed.accounts.map((a) => ({ address: a.address, role: a.role })), splInterfaceBumps: [...listed.splInterfaceBumps] };
}

/** A public order, as its instruction. */
export interface PublicOrderInstruction {
  readonly instruction: Instruction;
  /** What the order note commits to, and its hidden owner: what its maker keeps to find the order again. */
  readonly built: BuiltPublicOrder;
}

/**
 * The instruction that makes a public order. `wallet` is the Solana address
 * that holds the lamports, signs and pays; `maker` is the viewing key of the
 * same person, or her shielded keypair. What the order buys is paid to the
 * address its terms name.
 */
export async function publicOrderInstruction(program: Address, wallet: Address, maker: DepositKeys, order: PublicOrder): Promise<PublicOrderInstruction> {
  const built = publicOrder(maker, order);
  const { accounts } = await ringDepositAccounts(program, wallet, [DepositAsset.sol()]);
  return { instruction: { programAddress: program, accounts, data: built.data }, built };
}

/**
 * The instruction that creates a market: the market, its creator (who signs
 * and pays), the mint, the token program, the system program.
 */
export function createMarketInstruction(program: Address, creator: Address, creation: MarketCreation): Instruction {
  const mint = getAddressDecoder().decode(creation.config.market.mint);
  return {
    programAddress: program,
    accounts: [
      { address: creation.config.market.account, role: AccountRole.WRITABLE },
      { address: creator, role: AccountRole.WRITABLE_SIGNER },
      { address: mint, role: AccountRole.WRITABLE },
      { address: TOKEN_PROGRAM, role: AccountRole.READONLY },
      { address: SYSTEM_PROGRAM, role: AccountRole.READONLY },
    ],
    data: createMarketData(creation),
  };
}

/**
 * The instruction with which a creator deposits the two notes her market is
 * created for: the whole supply of the token, from her own token account
 * for the mint, and one lamport. `wallet` is her Solana address, `creator`
 * her viewing key, or her shielded keypair.
 */
export async function creationDepositInstruction(program: Address, wallet: Address, creator: DepositKeys, market: MarketAddress, notes: readonly [CreationNote, CreationNote]): Promise<Instruction> {
  const mint = getAddressDecoder().decode(market.mint);
  const source = await getAssociatedTokenAddress(wallet, mint, TOKEN_PROGRAM);
  const { accounts, splInterfaceBumps } = await ringDepositAccounts(program, wallet, [DepositAsset.spl({ mint, sourceTokenAccount: source, tokenProgram: TOKEN_PROGRAM }), DepositAsset.sol()]);
  const bump = splInterfaceBumps[0];
  if (splInterfaceBumps.length !== 1 || bump === undefined) throw new RangeError('a creation deposits one token');
  return { programAddress: program, accounts, data: creationDeposit(creator, market, SUPPLY, bump, notes) };
}

/** What a creator decides and draws when she creates a market. */
export interface NewMarket {
  /** The mint of the token. Its whole supply is in the creator's own token account for it, and nowhere else. */
  readonly mint: Address;
  /** The fee of the market, for good: 200, 300 or 400 hundredths of a percent. */
  readonly bps: FeeTierBps;
  readonly name: string;
  readonly symbol: string;
  /** Where the token's description is. May be empty. */
  readonly link: string;
  /** The viewing key of the service that runs the program's markets: 33 bytes. It is public. */
  readonly serviceViewingKey: Uint8Array;
  /** The owner hash the program pays the platform's share of the fees to: a constant of the program. */
  readonly platformOwnerHash: Uint8Array;
  /** What she draws for the two notes: the whole supply, and one lamport. See `drawCreationNote`. */
  readonly notes: readonly [CreationNote, CreationNote];
}

/**
 * A market's creator, as a creation needs her: her viewing key, for the two
 * deposits, and her shielded address, to whose owner her share of every fee
 * is paid. A shielded keypair is both.
 */
export interface MarketCreator extends DepositKeys {
  shieldedAddress(): ShieldedAddress;
}

/** A market's creation, ready to send: two transactions of one instruction each, in this order. */
export interface MarketCreationInstructions {
  readonly market: MarketAddress;
  /** Creates the market's account. It names the two notes the market is created for, before they exist. */
  readonly create: Instruction;
  /** Deposits those two notes: the whole supply of the token and one lamport. */
  readonly deposit: Instruction;
}

/**
 * The two instructions with which a creator creates a market, from what she
 * decides and draws. `wallet` is her Solana address, which signs and pays
 * both; `creator` her shielded keys, to whose owner her share of every fee
 * is paid for as long as the market trades. The market can be opened when
 * both have landed: the service makes the opening, and she sends it.
 */
export async function marketCreationInstructions(program: Address, wallet: Address, creator: MarketCreator, market: NewMarket): Promise<MarketCreationInstructions> {
  const address = await marketAddress(program, market.mint, market.serviceViewingKey);
  const ring = ringElement(program);
  const nobody = new Uint8Array(32);
  const owner = (note: CreationNote): Uint8Array => ownerUtxoHash(address.shielded.ownerHash(), bytes32(note.blinding));
  const notes = [depositNoteHash(ring, address.mint, SUPPLY, nobody, owner(market.notes[0])), depositNoteHash(ring, SOL_ASSET, 1n, nobody, owner(market.notes[1]))] as const;
  const create = createMarketInstruction(program, wallet, {
    config: { market: address, ring, bps: market.bps, creatorOwnerHash: creator.shieldedAddress().ownerHash(), platformOwnerHash: market.platformOwnerHash },
    notes,
    name: market.name,
    symbol: market.symbol,
    link: market.link,
  });
  return { market: address, create, deposit: await creationDepositInstruction(program, wallet, creator, address, market.notes) };
}

const unhex = (text: string): Uint8Array => {
  if (!/^([0-9a-f]{2})*$/.test(text)) throw new RangeError('not hex');
  const out = new Uint8Array(text.length / 2);
  for (let i = 0; i < out.length; i++) out[i] = Number.parseInt(text.slice(2 * i, 2 * i + 2), 16);
  return out;
};

/**
 * An instruction the service handed out at its door, for a creator to sign
 * and send: the opening of her market. The service made it, with its proof.
 * `creator` is who will sign: an instruction that asks for any other
 * signature is refused, whatever the service said.
 */
export function doorInstruction(handed: DoorInstruction, creator: Address): Instruction {
  const decode = getAddressDecoder();
  const accounts = handed.accounts.map((a) => ({ address: decode.decode(unhex(a.key)), role: role(a.signer, a.writable) }));
  for (const a of accounts) {
    if ((a.role === AccountRole.WRITABLE_SIGNER || a.role === AccountRole.READONLY_SIGNER) && a.address !== creator) throw new RangeError('the instruction asks for a signature that is not the creator\'s');
  }
  return { programAddress: decode.decode(unhex(handed.program)), accounts, data: unhex(handed.data) };
}

/** What a transaction of this file offers for a compute unit, in millionths of a lamport, if nothing else is said. */
export const DEFAULT_MICRO_LAMPORTS_PER_UNIT = 1_000;

/** What a transaction is made from, besides its instruction. */
export interface Envelope {
  /** The wallet that signs and pays. */
  readonly payer: Address;
  /** A recent blockhash of the ledger, and the last block height it is good for. */
  readonly lifetime: Lifetime;
  /** The compute units the transaction asks for: one of `COMPUTE_UNITS`. */
  readonly computeUnits: number;
  /** What it offers for a compute unit, in millionths of a lamport. */
  readonly microLamportsPerUnit?: number;
}

/**
 * One transaction of version 1 with one instruction, not yet signed. Version
 * 1 names the compute units and the priority fee in the message itself: the
 * transaction holds no instruction for the compute budget.
 */
export function ghostTransaction(instruction: Instruction, envelope: Envelope): Transaction {
  const signers = (instruction.accounts ?? []).filter((a) => a.role === AccountRole.WRITABLE_SIGNER || a.role === AccountRole.READONLY_SIGNER);
  if (signers.some((a) => a.address !== envelope.payer)) throw new RangeError('one wallet signs a transaction of the engine, and it pays');
  return composeV1({
    feePayer: envelope.payer,
    lifetime: envelope.lifetime,
    instructions: [instruction],
    computeUnitLimit: envelope.computeUnits,
    priorityFeeLamports: priorityFeeFor(envelope.microLamportsPerUnit ?? DEFAULT_MICRO_LAMPORTS_PER_UNIT, envelope.computeUnits),
  });
}
V62B_FILE_03
mkdir -p "$C/repo/shared/src/ghost-engine"
cat > "$C/repo/shared/src/ghost-engine/draw.ts" <<'V62B_FILE_04'
/**
 * What a wallet draws at random when it makes an order or creates a market.
 *
 * Each value is used once. The blinding of a note is what hides its owner:
 * whoever knows it and the owner can find the note. The others tell two
 * deposits apart and key the encryption of what a deposit carries.
 *
 * Every 32 bytes drawn here begin with a zero byte, so that they are numbers
 * the pool's circuits can take whatever they are used for. The randomness is
 * the platform's own (`crypto.getRandomValues`), in a browser and on a server.
 */
import type { CreationNote } from './order.js';

const random = (bytes: number): Uint8Array => {
  const out = new Uint8Array(bytes);
  globalThis.crypto.getRandomValues(out);
  return out;
};

/** 32 bytes, the first of them zero. */
export function drawElement(): Uint8Array {
  const out = random(32);
  out[0] = 0;
  return out;
}

/** The blinding of a note. */
export const drawBlinding = drawElement;
/** What a note is found by. Nothing reads it. */
export const drawViewTag = drawElement;

/** Sixteen bytes for the encryption of what a deposit carries. */
export function drawSalt(): Uint8Array {
  return random(16);
}

/** A number that tells an order from another with the same terms. */
export function drawNonce(): bigint {
  return new DataView(random(8).buffer).getBigUint64(0, true);
}

/** What a creator draws for one of the two notes her market is created for. */
export function drawCreationNote(): CreationNote {
  return { blinding: drawBlinding(), context: drawElement(), salt: drawSalt(), viewTag: drawViewTag() };
}

/**
 * The seed of a launch's mint: 32 digits and small letters. The mint's
 * address is made from its creator's address and this, so two launches of
 * one creator are two mints.
 */
export function drawMintSeed(): string {
  return Array.from(random(16), (b) => b.toString(16).padStart(2, '0')).join('');
}
V62B_FILE_04
mkdir -p "$C/repo/shared/src/ghost-engine"
cat > "$C/repo/shared/src/ghost-engine/index.ts" <<'V62B_FILE_05'
/**
 * The GHOST engine, for the launchpad: the arithmetic of a market, the doors
 * of the service that runs the markets, the orders a wallet can make, the
 * instructions and transactions that carry them, the mint of a launch, this
 * site's own routes to the service, what a wallet does from beginning to
 * end (a launch, a purchase, a creator asking for her fees), and how it reads
 * what a market paid it.
 */
export * from './profile.js';
export * from './doors.js';
export * from './order.js';
export * from './instructions.js';
export * from './draw.js';
export * from './mint.js';
export * from './site.js';
export * from './notes.js';
export * from './flows.js';
V62B_FILE_05
mkdir -p "$C/repo/server/src"
cat > "$C/repo/server/src/ghost-engine.ts" <<'V62B_FILE_06'
/**
 * The GHOST engine, as this site's pages may ask it.
 *
 * The service that runs GHOST markets listens on its own machine and knows
 * nobody: whoever reaches its door may ask anything. This router is what
 * stands between it and the public. It passes on five things and nothing
 * else, and says one thing of its own (`/config`): which program the engine
 * is and which two shielded addresses belong to it, all of them public, so
 * that a wallet can make an order the service can read.
 *
 *   - what a market is shown to be worth (`/market`), in steps and rounded;
 *   - what an order would get against what is shown (`/quote`): an estimate;
 *   - a shielded address to pay, which whoever trades from shielded notes
 *     gives the service so that it can read their orders (`/register`);
 *   - the instructions that open a market, for its creator to sign and send
 *     (`/opening`);
 *   - the wish that a creator's fee ledger be paid out (`/claim`). It is
 *     paid to the address the market was created with, whoever asks.
 *
 * It never passes on the service's status, and it never asks the service for
 * a turn: both are for whoever runs the service. The status moves with every
 * order and every fill, which is exactly what a view in steps is there to
 * keep from the public.
 *
 * The service has one thread, and reads the ledger before it answers. So
 * what is shown is kept here for a moment, one request for the same thing
 * waits for another, and each visitor may ask only so often.
 */
import { address } from '@solana/kit';
import express from 'express';
import { DoorError, type GhostDoors, type Hex32, ghostDoors, isHex32 } from '../../shared/src/ghost-engine/doors.js';
import { FEE_TIERS_BPS, GRADUATION_QUOTE, GRADUATION_VALUATION, START_VALUATION, SUPPLY, curveProgress } from '../../shared/src/ghost-engine/profile.js';
import { asyncRoute, clientIp, type RateLimiter, sendError } from './http.js';

/** How long what the service showed is kept here, in milliseconds. A view changes once in many slots. */
const KEPT_MS = 2_000;
/** What one visitor may ask in a minute: to be shown something, to tell the service something, and for an opening, which is a proof the service makes. */
const READS_A_MINUTE = 120;
const WRITES_A_MINUTE = 6;
const OPENINGS_A_MINUTE = 6;
const AMOUNT = /^(0|[1-9][0-9]{0,19})$/;
const U64 = (1n << 64n) - 1n;

export interface GhostEngineOptions {
  /** A client of the service's doors, in place of one made from the address. For tests. */
  readonly doors?: GhostDoors;
  /** The clock. For tests. */
  readonly now?: () => number;
  /**
   * What a wallet has to know of the engine, in place of what the
   * environment says: the GHOST program's address, and the shielded
   * addresses of the service and of the platform, 99 bytes in lower-case hex
   * each. The service prints its own when it starts; the platform's is the
   * one the service was started with. All three are public.
   */
  readonly engine?: { readonly program?: string | undefined; readonly service?: string | undefined; readonly platform?: string | undefined };
}

const SHIELDED = /^[0-9a-f]{198}$/;

/** What `/config` answers, or nothing where the three values are not all there and what they should be. */
function engineConfig(given: GhostEngineOptions['engine']): { program: string; service: string; platform: string } | undefined {
  const program = given?.program ?? process.env['GHOST_ENGINE_PROGRAM'];
  const service = given?.service ?? process.env['GHOST_ENGINE_SERVICE_ADDRESS'];
  const platform = given?.platform ?? process.env['GHOST_ENGINE_PLATFORM_ADDRESS'];
  if (!program || !service || !platform || !SHIELDED.test(service) || !SHIELDED.test(platform)) return undefined;
  try {
    return { program: address(program), service, platform };
  } catch {
    return undefined;
  }
}

/** What this site says of the launch profile every market follows. Constants, in lamports and base units, as text. */
const PROFILE = Object.freeze({
  supply: SUPPLY.toString(),
  startValuation: START_VALUATION.toString(),
  graduationValuation: GRADUATION_VALUATION.toString(),
  graduationQuote: GRADUATION_QUOTE.toString(),
  feeTiersBps: [...FEE_TIERS_BPS],
  creatorShare: '3/10',
});

/**
 * `serviceUrl` is where the service's door is, as `http://127.0.0.1:port`:
 * the service and this server run on the same machine. Without it every
 * route answers that the engine is not connected, and nothing else changes.
 */
export function ghostEngineRouter(serviceUrl: string | undefined, limiter: RateLimiter, options: GhostEngineOptions = {}) {
  let doors: GhostDoors | undefined = options.doors;
  try {
    if (!doors && serviceUrl) doors = ghostDoors({ baseUrl: serviceUrl, timeoutMs: 8_000 });
  } catch {
    /* an address that is none: fail closed without disrupting the rest of the site */
  }
  const now = options.now ?? Date.now;
  const engine = engineConfig(options.engine);
  const kept = new Map<string, { until: number; value: unknown }>();
  const asking = new Map<string, Promise<unknown>>();
  const router = express.Router();

  /** One answer for everybody who asks the same thing at the same moment, kept for a moment. */
  async function once<T>(key: string, ask: () => Promise<T>): Promise<T> {
    const have = kept.get(key);
    if (have && have.until > now()) return have.value as T;
    const under = asking.get(key);
    if (under) return under as Promise<T>;
    const going = ask()
      .then((value) => {
        if (kept.size > 5_000) kept.clear();
        kept.set(key, { until: now() + KEPT_MS, value });
        return value;
      })
      .finally(() => asking.delete(key));
    asking.set(key, going);
    return going;
  }

  /** Runs a route against the service, and says plainly when the service is not there or not itself. */
  function route(kind: 'read' | 'write' | 'opening', handler: (service: GhostDoors, request: express.Request, response: express.Response) => Promise<unknown>) {
    return asyncRoute(async (request, response) => {
      response.setHeader('cache-control', 'no-store');
      if (!limiter.take(`ghost-engine:${kind}:${clientIp(request)}`, kind === 'read' ? READS_A_MINUTE : kind === 'write' ? WRITES_A_MINUTE : OPENINGS_A_MINUTE, 60_000)) {
        return sendError(response, 429, 'RATE_LIMIT', 'Too many requests to the GHOST engine.');
      }
      if (!doors) return sendError(response, 503, 'ENGINE_NOT_CONNECTED', 'The GHOST engine is not connected to this site.');
      try {
        await handler(doors, request, response);
      } catch (error) {
        if (!(error instanceof DoorError)) throw error;
        // What the service said is not passed on: a visitor is told that it did not answer, and no more.
        return sendError(response, error.status === 503 ? 503 : 502, 'ENGINE_UNAVAILABLE', 'The GHOST engine did not answer.');
      }
    });
  }

  const mintOf = (response: express.Response, value: unknown): Hex32 | undefined => {
    if (typeof value === 'string' && isHex32(value)) return value;
    sendError(response, 400, 'BAD_MINT', 'A market is named by its mint: 32 bytes in lower-case hex.');
    return undefined;
  };

  router.get('/profile', (_request, response) => {
    response.setHeader('cache-control', 'public, max-age=3600');
    response.json(PROFILE);
  });

  // Which program and which addresses the engine is. Without them a page can show a market and can send nothing.
  router.get('/config', (_request, response) => {
    response.setHeader('cache-control', 'no-store');
    if (!doors || !engine) return sendError(response, 503, 'ENGINE_NOT_CONNECTED', 'The GHOST engine is not connected to this site.');
    response.json(engine);
  });

  router.get(
    '/market/:mint',
    route('read', async (service, request, response) => {
      const mint = mintOf(response, request.params['mint']);
      if (!mint) return;
      const answer = await once(`market ${mint}`, () => service.market(mint));
      if (!answer.shown) return response.json({ shown: false, why: answer.why });
      response.json({
        shown: true,
        // The slot what is shown is of: it changes in steps, and is rounded. It is not the market as it is now.
        slot: answer.slot.toString(),
        phase: answer.phase,
        valuation: answer.valuation.toString(),
        progress: curveProgress({ phase: answer.phase, valuation: answer.valuation }),
      });
    }),
  );

  router.get(
    '/quote/:mint',
    route('read', async (service, request, response) => {
      const mint = mintOf(response, request.params['mint']);
      if (!mint) return;
      const { side, amount } = request.query;
      if ((side !== 'buy' && side !== 'sell') || typeof amount !== 'string' || !AMOUNT.test(amount) || BigInt(amount) === 0n || BigInt(amount) > U64) {
        return sendError(response, 400, 'BAD_QUOTE', 'A quote is asked for with a side, buy or sell, and an amount: lamports for a buy, base units for a sale.');
      }
      const answer = await once(`quote ${mint} ${side} ${amount}`, () => service.quote(mint, side, BigInt(amount)));
      if (!answer.quoted) return response.json({ quoted: false, why: answer.why });
      // An estimate: it is made from what is shown, not from the market as it is. An order names its own limit.
      response.json({ quoted: true, estimate: true, out: answer.out.toString(), fee: answer.fee.toString(), price: answer.price.toString(), change: answer.change.toString(), graduates: answer.graduates });
    }),
  );

  // The service makes a proof when it is asked for an opening: that is work, and is asked for as seldom as a change.
  router.get(
    '/opening/:mint',
    route('opening', async (service, request, response) => {
      const mint = mintOf(response, request.params['mint']);
      if (!mint) return;
      const answer = await service.opening(mint);
      response.json(answer.ready ? { ready: true, instructions: answer.instructions } : { ready: false, why: answer.why });
    }),
  );

  router.use(express.json({ limit: '4kb' }));

  router.post(
    '/register',
    route('write', async (service, request, response) => {
      const address = (request.body as { address?: unknown } | undefined)?.address;
      if (typeof address !== 'string' || !/^[0-9a-f]{198}$/.test(address)) return sendError(response, 400, 'BAD_ADDRESS', 'A shielded address is 99 bytes in lower-case hex.');
      const answer = await service.register(address);
      // How many orders the service could read because of it is not passed on: it says something of other people's orders.
      response.json({ registered: answer.registered });
    }),
  );

  router.post(
    '/claim',
    route('write', async (service, request, response) => {
      const mint = mintOf(response, (request.body as { market?: unknown } | undefined)?.market);
      if (!mint) return;
      const answer = await service.claim(mint, 'creator');
      response.json({ claim: answer });
    }),
  );

  // Everything else at this address is nothing this site passes on, the service's status and its turns least of all.
  router.use((_request, response) => sendError(response, 404, 'NOT_FOUND', 'The GHOST engine has no such page here.'));
  return router;
}
V62B_FILE_06
mkdir -p "$C/repo/web"
cat > "$C/repo/web/ghost-engine.html" <<'V62B_FILE_07'
<!doctype html><html lang="en"><head>
<!--#head-->
<title>GHOST engine — markets shown in steps | privacycash.fun</title>
<meta name="description" content="A GHOST market shows its price in steps and rounded, and keeps its orders out of sight. Read what a market is shown to be worth and what an order would get, launch a token, and buy with a public order. Test stage: not deployed, not audited.">
<link rel="canonical" href="https://privacycash.fun/ghost-engine">
</head><body data-page="protocol">
<!--#header-->
<div class="site-shell"><main>
<header class="page-head panel pixel-corners"><div><span class="eyebrow">GHOST ENGINE / TEST STAGE</span><h1>A price in steps. Orders out of sight.</h1><p>A GHOST market has no order book anybody can read. What the public is shown of it is one number, the value of the whole supply, which changes in steps and is rounded. Orders are notes in the shielded pool: their limit, their last slot and the address they pay are not public.</p><p class="engine-stage" id="engine-stage">This engine has passed its tests on a local validator with test keys. It is not deployed, it has not been audited, and no real funds can use it.</p></div></header>
<section class="section-tight" aria-labelledby="engine-market-title"><div class="section-head"><div><span class="eyebrow">01 / WHAT IS SHOWN</span><h2 id="engine-market-title">A market</h2></div><p id="engine-state">Not asked yet.</p></div>
<form id="engine-form" class="engine-form" novalidate autocomplete="off"><label class="field"><span>Token address</span><div class="input-shell"><input id="engine-mint" name="mint" inputmode="text" placeholder="The mint of a GHOST market" spellcheck="false"></div></label><button class="btn" id="engine-show" type="submit">Show</button></form>
<dl class="engine-facts" id="engine-facts" hidden><div><dt>Phase</dt><dd id="engine-phase">—</dd></div><div><dt>Worth of the whole supply</dt><dd id="engine-valuation">—</dd></div><div><dt>Price of one token</dt><dd id="engine-price">—</dd></div><div><dt>Shown as of slot</dt><dd id="engine-slot">—</dd></div></dl>
<div class="engine-curve" id="engine-curve" hidden><div class="engine-curve-bar"><span id="engine-progress"></span></div><p id="engine-progress-text">—</p></div>
<p class="hint">What is shown changes once in many slots and is rounded: it is not the market as it is at this moment. Small trades inside a step do not show at all.</p></section>
<section class="section" aria-labelledby="engine-quote-title"><div class="section-head"><div><span class="eyebrow">02 / AN ESTIMATE</span><h2 id="engine-quote-title">What an order would get</h2></div><p>Made from what is shown, not from the market as it is.</p></div>
<form id="engine-quote-form" class="engine-form" novalidate autocomplete="off"><label class="field"><span>Side</span><select id="engine-side"><option value="buy">Buy with SOL</option><option value="sell">Sell tokens</option></select></label><label class="field"><span id="engine-amount-label">You pay</span><div class="input-shell"><input id="engine-amount" inputmode="decimal" placeholder="0.00" autocomplete="off"><span class="input-unit" id="engine-amount-unit">SOL</span></div></label><button class="btn secondary" id="engine-quote" type="submit" disabled>Estimate</button></form>
<dl class="engine-facts" id="engine-quote-facts" hidden><div><dt>You would get</dt><dd id="engine-out">—</dd></div><div><dt>Fee</dt><dd id="engine-fee">—</dd></div><div><dt>Completes the curve</dt><dd id="engine-graduates">—</dd></div></dl>
<p class="hint" id="engine-quote-state">An order names its own limit. It is filled at the market's true price or not at all, so an estimate can only be wrong in what it promises, never in what is taken.</p>
<form id="engine-order-form" class="engine-form" novalidate autocomplete="off" hidden><label class="field"><span>Filled only if the price is within</span><select id="engine-tolerance"><option value="100">1% of the estimate</option><option value="300" selected>3% of the estimate</option><option value="500">5% of the estimate</option><option value="1000">10% of the estimate</option></select></label><label class="field"><span>Good for</span><select id="engine-good-for"><option value="150">about a minute</option><option value="750" selected>about five minutes</option><option value="9000">about an hour</option></select></label><button class="btn" id="engine-order" type="submit">Place this order</button></form>
<p class="hint" id="engine-order-state">What is shown is rounded down, by up to one part in a hundred: an order whose limit is closer to the estimate than that is often not filled.</p></section>
<section class="section" aria-labelledby="engine-rules-title"><div class="section-head"><div><span class="eyebrow">03 / THE SAME FOR EVERY MARKET</span><h2 id="engine-rules-title">The launch profile</h2></div></div>
<dl class="engine-facts"><div><dt>Supply</dt><dd>1,000,000,000 tokens, all of it on the curve</dd></div><div><dt>First price</dt><dd>30 SOL for the whole supply</dd></div><div><dt>The curve is complete at</dt><dd>420 SOL for the whole supply</dd></div><div><dt>Fee</dt><dd>2%, 3% or 4%, chosen once by the creator</dd></div><div><dt>Who gets the fee</dt><dd>Three tenths the creator, the rest the platform</dd></div><div><dt>After the curve</dt><dd>A pool of everything the curve collected. Nobody can take it out.</dd></div></dl>
<p class="hint">Confidential, not anonymous. A deposit names its maker and its amount, as any deposit into the shielded pool does. Whoever runs the service that fills the orders can read every order.</p></section>
<section class="section" aria-labelledby="engine-launch-title"><div class="section-head"><div><span class="eyebrow">04 / A LAUNCH</span><h2 id="engine-launch-title">Launch a token</h2></div><p id="engine-launch-state">Three transactions, each signed by you alone.</p></div>
<form id="engine-launch-form" class="engine-form" novalidate autocomplete="off"><label class="field"><span>Name</span><div class="input-shell"><input id="engine-launch-name" name="name" maxlength="32" placeholder="Up to 32 characters"></div></label><label class="field"><span>Symbol</span><div class="input-shell"><input id="engine-launch-symbol" name="symbol" maxlength="10" placeholder="Capitals and digits, up to 10" spellcheck="false"></div></label><label class="field"><span>Link, if there is one</span><div class="input-shell"><input id="engine-launch-link" name="link" maxlength="200" inputmode="url" placeholder="Where the token is described" spellcheck="false"></div></label><label class="field"><span>Fee of the market, for good</span><select id="engine-launch-fee"><option value="200">2%</option><option value="300" selected>3%</option><option value="400">4%</option></select></label><button class="btn" id="engine-launch" type="submit">Launch</button></form>
<ol class="engine-steps" id="engine-launch-steps" hidden><li id="engine-step-token" data-state="waiting">The token: its mint, its whole supply, and the shielded pool's own account for it</li><li id="engine-step-market" data-state="waiting">The market, and the whole supply deposited for it: both or neither</li><li id="engine-step-address" data-state="waiting">Your shielded address, told to the service that pays your share of the fees</li><li id="engine-step-opening" data-state="waiting">The opening: the service proves it, you send it</li></ol>
<dl class="engine-facts" id="engine-launch-facts" hidden><div><dt>Token address</dt><dd id="engine-launch-mint">—</dd></div><div><dt>Market account</dt><dd id="engine-launch-market">—</dd></div></dl>
<p class="hint">A launch costs about 0.015 SOL, nearly all of it what the five accounts it creates must hold. The supply and the fee cannot be changed afterwards: creating the market takes the ability to mint away from you, for good. The whole supply goes onto the curve; you keep none of it.</p></section>
<section class="section" aria-labelledby="engine-fees-title"><div class="section-head"><div><span class="eyebrow">05 / A CREATOR'S SHARE</span><h2 id="engine-fees-title">The fees of a market's creator</h2></div><p id="engine-fees-state">For the market shown above.</p></div>
<form id="engine-fees-form" class="engine-form" novalidate><button class="btn secondary" id="engine-fees" type="submit" disabled>Ask that they be paid</button></form>
<p class="hint">Three tenths of every fee of a market are owed to its creator. The service pays them to the shielded address the market was created with and to no other, whoever asks, in a transaction of its own.</p></section>
<section class="section" aria-labelledby="engine-paid-title"><div class="section-head"><div><span class="eyebrow">06 / WHAT YOU WERE PAID</span><h2 id="engine-paid-title">What this market paid you</h2></div><p id="engine-paid-state">For the market shown above.</p></div>
<form id="engine-paid-form" class="engine-form" novalidate><button class="btn secondary" id="engine-paid" type="submit" disabled>Look on the ledger</button></form>
<dl class="engine-facts" id="engine-paid-facts" hidden><div><dt>Tokens you hold</dt><dd id="engine-paid-tokens">—</dd></div><div><dt>SOL you hold in notes</dt><dd id="engine-paid-sol">—</dd></div><div><dt>Read</dt><dd id="engine-paid-read">—</dd></div></dl>
<ul class="engine-orders" id="engine-paid-notes"></ul>
<p class="hint">A market pays in notes of the shielded pool: what an order bought, an order paid back, a creator's share of the fees. This page reads the market's newest transactions from the ledger and tries your wallet's viewing key on every output of them. Nothing is sent, and the service is not asked. A note you hold here can be spent in the engine's ring only, with a proof from your wallet: this page cannot sell or withdraw it yet.</p></section>
<section class="section" aria-labelledby="engine-orders-title"><div class="section-head"><div><span class="eyebrow">07 / KEPT IN THIS BROWSER</span><h2 id="engine-orders-title">Orders you made here</h2></div><p id="engine-orders-state">None.</p></div>
<ul class="engine-orders" id="engine-orders"></ul>
<p class="hint">An order that is not filled by its last slot is paid back to you, whole, by the service: when it next has nothing else to do, which can take a while. Look under "What this market paid you": it comes back as a note in SOL. What is kept here is what your wallet would need to have an order paid back without the service. It stays in this browser and nowhere else.</p></section>
</main><!--#footer--></div><script type="module" src="/src/pages/ghost-engine.ts"></script></body></html>
V62B_FILE_07
mkdir -p "$C/repo/web/src"
cat > "$C/repo/web/src/ghost-engine.ts" <<'V62B_FILE_08'
/**
 * The GHOST engine, as a page asks this site for it, and what the page does
 * with numbers, words and what it keeps.
 *
 * The site passes on what a market is shown to be worth and what an order
 * would get against what is shown. Amounts travel as text and are whole
 * numbers here: lamports, and base units of a token.
 *
 * Nothing in this file needs a browser: the wallet and the ledger of a page
 * are in `ghost-engine-wallet.ts`.
 */
import type { Address } from '@solana/kit';
import type { ShieldedAddress } from '@heliuslabs/spr/keypair';
import { type EngineLedger, type Fate, FlowError, HISTORY_PAGE, type KeptTerms, type MarketNote, type Paid } from '../../shared/src/ghost-engine/flows.js';
import { type MarketAddress, type OrderTerms, orderHash, publicOrderNote } from '../../shared/src/ghost-engine/order.js';
import { GRADUATION_VALUATION, PRICE_UNIT, SUPPLY, type Phase, type Side } from '../../shared/src/ghost-engine/profile.js';
import { EngineUnavailable, type Estimate, type ShownMarket, engineSite } from '../../shared/src/ghost-engine/site.js';

export { EngineUnavailable, mintHex } from '../../shared/src/ghost-engine/site.js';
export type { Estimate, ShownMarket } from '../../shared/src/ghost-engine/site.js';

/** This site's routes to the engine, from a page of this site. */
export const site = engineSite({ baseUrl: '/api/ghost-engine' });

export function showMarket(mint: string): Promise<ShownMarket> {
  return site.market(mint);
}

export function estimate(mint: string, side: Side, amount: bigint): Promise<Estimate> {
  return site.quote(mint, side, amount);
}

/** An amount of whole units with so many decimals, as text, without rounding through a floating point number. */
export function units(amount: bigint, decimals: number, shown = decimals): string {
  const scale = 10n ** BigInt(decimals);
  const fraction = (amount % scale).toString().padStart(decimals, '0').slice(0, shown).replace(/0+$/, '');
  const head = (amount / scale).toString().replace(/\B(?=(\d{3})+(?!\d))/g, ',');
  return fraction ? `${head}.${fraction}` : head;
}

/** What somebody typed as an amount with so many decimals, as a whole number of the smallest unit. `null` for what is none. */
export function typed(text: string, decimals: number): bigint | null {
  const match = /^(\d{1,12})(?:\.(\d*))?$/.exec(text.trim().replace(/,/g, ''));
  if (!match) return null;
  const fraction = match[2] ?? '';
  if (fraction.length > decimals) return null;
  const value = BigInt(match[1] ?? '0') * 10n ** BigInt(decimals) + BigInt(fraction.padEnd(decimals, '0') || '0');
  return value > 0n ? value : null;
}

/** The decimals of every GHOST market's token: a thousand million tokens are the whole supply. */
export const TOKEN_DECIMALS = 6;

/** The price of one token in lamports, as a view shows it. */
export function lamportsPerToken(valuation: bigint): bigint {
  return (valuation * 10n ** BigInt(TOKEN_DECIMALS)) / SUPPLY;
}

/** How a view reads in words. */
export function phaseWords(phase: Phase): string {
  return phase === 'curve' ? `On its curve, up to ${units(GRADUATION_VALUATION, 9)} SOL` : 'A pool: the curve is complete';
}

/**
 * The price of one token in SOL, as a view shows it, as text: the valuation
 * of the whole supply over the supply, to twelve decimals. A token costs a
 * few hundred-millionths of a SOL, so whole lamports say too little.
 */
export function priceOfOneToken(valuation: bigint): string {
  return units((valuation * 10n ** BigInt(TOKEN_DECIMALS + 9)) / SUPPLY, 18, 12);
}

/**
 * An order's limit as the price of one token in SOL, as text, to twelve
 * decimals. A limit is lamports for a base unit, times a million million.
 */
export function limitOfOneToken(limit: bigint): string {
  return units((limit * 10n ** BigInt(TOKEN_DECIMALS + 9)) / PRICE_UNIT, 18, 12);
}

/** How far an order may be filled from its estimate, in hundredths of a percent: what a page offers, the second by default. */
export const TOLERANCES_BPS = [100, 300, 500, 1_000] as const;
/** For how many slots an order may be filled: what a page offers, the second by default. A slot is about four tenths of a second. */
export const GOOD_FOR_SLOTS = [150n, 750n, 9_000n] as const;

/** For how long an order of so many slots may be filled, in words. */
export function goodForWords(slots: bigint): string {
  const seconds = Number(slots) * 0.4;
  if (seconds < 90) return 'about a minute';
  if (seconds < 3_000) return `about ${Math.round(seconds / 60)} minutes`;
  return seconds < 5_400 ? 'about an hour' : `about ${Math.round(seconds / 3_600)} hours`;
}

/** Why something a page tried did not get through, as a sentence for whoever tried. */
export function whyNot(error: unknown): string {
  if (error instanceof FlowError) {
    const more = error.said && error.code !== 'BAD_FORM' ? ` (${error.said.slice(0, 160)})` : '';
    return `${error.message}${more}`;
  }
  if (error instanceof EngineUnavailable) {
    if (error.code === 'ENGINE_NOT_CONNECTED') return 'The GHOST engine is not connected to this site.';
    if (error.code === 'RATE_LIMIT') return 'Asked too often. Wait a minute.';
    return 'The GHOST engine did not answer.';
  }
  return error instanceof Error && error.message ? error.message : 'That did not work.';
}

/* ------------------------------------------------------------------ */
/* What a market paid a wallet                                         */
/* ------------------------------------------------------------------ */

/** A note a market paid, as a line of a list. `mint` is the market's token: a market pays in its token and in SOL. */
export function noteWords(note: Pick<MarketNote, 'asset' | 'amount' | 'slot' | 'spent' | 'paidBack'>, mint: string): string {
  const what = note.asset === mint ? `${units(note.amount, TOKEN_DECIMALS)} tokens` : `${units(note.amount, 9)} SOL`;
  // An order paid back is no payment: it is what the order held, come back whole because nobody filled it.
  const how = note.paidBack ? `paid back in slot ${note.slot}: an order of yours that was not filled` : `paid in slot ${note.slot}`;
  return `${what}, ${how}${note.spent ? ', spent since' : ''}`;
}

/** How much of a market's history a reading covered, in words. */
export function readWords(got: Pick<Paid, 'transactions' | 'tried' | 'more'>): string {
  const transactions = got.transactions === 1 ? 'One transaction' : `${got.transactions} transactions`;
  const outputs = got.tried === 1 ? 'one output' : `${got.tried} outputs`;
  return `${transactions} of this market, ${outputs} tried${got.more ? '. Older transactions of this market, if there are any, were not read' : ''}`;
}

/** What a reading came to, as a sentence for whoever asked. */
export function paidWords(got: Pick<Paid, 'notes' | 'more'>): string {
  const unspent = got.notes.filter((note) => !note.spent).length;
  if (got.notes.length === 0) return got.more ? 'None of what was read is yours. Older transactions of this market, if there are any, were not read.' : 'This market has paid this wallet nothing.';
  const held = unspent === 0 ? (got.notes.length === 1 ? 'It was spent' : 'All of them were spent') : unspent === got.notes.length ? (unspent === 1 ? 'It is unspent' : 'All of them are unspent') : `${unspent} of them ${unspent === 1 ? 'is' : 'are'} unspent`;
  return `${got.notes.length === 1 ? 'One note' : `${got.notes.length} notes`} of yours. ${held}, as far as the transactions that were read go.`;
}

/** How many transactions of a market one look at the ledger reads at most. */
export const PAID_PAGES = 5;
export const PAID_TRANSACTIONS = PAID_PAGES * HISTORY_PAGE;

/* ------------------------------------------------------------------ */
/* What a browser keeps                                                */
/* ------------------------------------------------------------------ */

/**
 * An order as the browser that made it keeps it. Nothing here is secret
 * from its maker, and all of it is needed to have the order paid back if it
 * is not filled: the terms, and the blinding of its note.
 */
export interface KeptOrder {
  readonly mint: string;
  readonly signature: string;
  readonly orderHash: string;
  readonly lamports: string;
  readonly limit: string;
  readonly lastSlot: string;
  readonly nonce: string;
  readonly blinding: string;
  readonly madeAt: number;
}

/** Where things are kept: a browser's own storage, or what a test hands in. */
export interface Keeps {
  getItem(key: string): string | null;
  setItem(key: string, value: string): void;
}

const ORDERS = 'ghost-engine:orders:';
const TEXT = /^[0-9A-Za-z]{1,128}$/;

/** The orders a wallet made in this browser, the newest first. What is kept and cannot be read is left out. */
export function keptOrders(keeps: Keeps, wallet: string): KeptOrder[] {
  let raw: unknown;
  try {
    raw = JSON.parse(keeps.getItem(ORDERS + wallet) ?? '[]');
  } catch {
    return [];
  }
  if (!Array.isArray(raw)) return [];
  const text = (v: unknown): v is string => typeof v === 'string' && TEXT.test(v);
  return raw.filter((o): o is KeptOrder => {
    const r = o as Record<string, unknown> | null;
    return typeof r === 'object' && r !== null && ['mint', 'signature', 'orderHash', 'lamports', 'limit', 'lastSlot', 'nonce', 'blinding'].every((k) => text(r[k])) && typeof r['madeAt'] === 'number';
  });
}

/** Keeps one more order of a wallet: the newest first, the last two hundred. */
export function keepOrder(keeps: Keeps, wallet: string, order: KeptOrder): void {
  const all = [order, ...keptOrders(keeps, wallet).filter((o) => o.signature !== order.signature)].slice(0, 200);
  keeps.setItem(ORDERS + wallet, JSON.stringify(all));
}

/* ------------------------------------------------------------------ */
/* What became of an order                                             */
/* ------------------------------------------------------------------ */

const HEX = /^([0-9a-f]{2})*$/;
const bytesOf = (text: string): Uint8Array | null => (HEX.test(text) ? Uint8Array.from(text.match(/../g) ?? [], (pair) => Number.parseInt(pair, 16)) : null);
const hexOf = (bytes: Uint8Array): string => Array.from(bytes, (byte) => byte.toString(16).padStart(2, '0')).join('');

/**
 * What it takes to learn what became of an order this browser kept: its
 * terms, and the commitment of its note, made again from the lamports, the
 * terms and the blinding that were kept. `pay` is the shielded address of
 * the wallet that made the order, and `market` the market's address at this
 * engine. `null` where what was kept is not an order of that wallet: its
 * terms then do not make the hash that was kept with it.
 */
export function keptTerms(order: KeptOrder, program: Address, market: MarketAddress, pay: ShieldedAddress): KeptTerms | null {
  const blinding = bytesOf(order.blinding);
  if (blinding === null || !/^[0-9]{1,20}$/.test(order.limit) || !/^[0-9]{1,20}$/.test(order.lastSlot) || !/^[0-9]{1,20}$/.test(order.nonce) || !/^[0-9]{1,20}$/.test(order.lamports)) return null;
  // What this page makes is a public order, and a public order is a purchase.
  const terms: OrderTerms = { side: 'buy', limit: BigInt(order.limit), lastSlot: BigInt(order.lastSlot), nonce: BigInt(order.nonce), pay };
  try {
    if (hexOf(orderHash(terms)) !== order.orderHash) return null;
    return { terms, note: publicOrderNote(program, { market, terms, lamports: BigInt(order.lamports), blinding }) };
  } catch {
    return null;
  }
}

/**
 * What became of an order, as the end of its line in the list. `more`: the
 * reading stopped before it had read the market's whole history, so an order
 * that reads as not paid may have been paid before that.
 */
export function fateWords(fate: Fate | null, more: boolean): string {
  if (fate === null) return 'what became of it cannot be told from what this browser kept';
  if (fate.state === 'filled') return `filled in slot ${fate.slot}`;
  if (fate.state === 'paid_back') return `not filled, and paid back in slot ${fate.slot}`;
  if (more) return 'not paid in what was read of this market; older transactions, if there are any, were not read';
  return fate.state === 'waiting' ? 'waiting: it can still be filled' : 'not filled, and its last slot has passed: it is paid back when the service next has nothing else to do';
}

/**
 * A ledger that is asked for each page of a history and for each
 * transaction once, however often a look at it asks: what a market paid a
 * wallet and what became of its orders are read from the same transactions.
 * It remembers for as long as it is held, which is one look: a transaction
 * that is confirmed does not change, a history does.
 */
export function remembering(ledger: EngineLedger): EngineLedger {
  const pages = new Map<string, ReturnType<EngineLedger['history']>>();
  const transactions = new Map<string, ReturnType<EngineLedger['transaction']>>();
  // What could not be had is asked for again: only an answer is remembered.
  const once = <T>(kept: Map<string, Promise<T>>, key: string, ask: () => Promise<T>): Promise<T> => {
    const had = kept.get(key);
    if (had !== undefined) return had;
    const asked = ask();
    kept.set(key, asked);
    asked.catch(() => kept.delete(key));
    return asked;
  };
  return {
    ...ledger,
    history: (address, limit, before) => once(pages, `${address} ${limit} ${before ?? ''}`, () => ledger.history(address, limit, before)),
    transaction: (signature) => once(transactions, signature, () => ledger.transaction(signature)),
  };
}
V62B_FILE_08
mkdir -p "$C/repo/web/src"
cat > "$C/repo/web/src/ghost-engine.css" <<'V62B_FILE_09'
/* The GHOST engine page: a form, a few facts, one bar. Everything else is the site's own. */
.engine-stage { margin-top: 0.75rem; padding: 0.6rem 0.8rem; border-left: 3px solid currentColor; opacity: 0.85; }
.engine-form { display: flex; flex-wrap: wrap; gap: 0.75rem; align-items: flex-end; margin: 0.75rem 0; }
.engine-form .field { flex: 1 1 16rem; min-width: 0; }
.engine-facts { display: grid; grid-template-columns: repeat(auto-fit, minmax(13rem, 1fr)); gap: 0.75rem 1.25rem; margin: 0.75rem 0; }
.engine-facts div { min-width: 0; }
.engine-facts dt { font-size: 0.8rem; opacity: 0.7; }
.engine-facts dd { margin: 0.15rem 0 0; font-variant-numeric: tabular-nums; overflow-wrap: anywhere; }
.engine-curve { margin: 0.75rem 0; }
.engine-curve-bar { height: 0.6rem; border: 1px solid currentColor; opacity: 0.9; }
.engine-curve-bar span { display: block; height: 100%; width: 0; background: currentColor; transition: width 200ms ease; }
@media (prefers-reduced-motion: reduce) { .engine-curve-bar span { transition: none; } }
.engine-steps { margin: 0.75rem 0; padding-left: 1.4rem; display: grid; gap: 0.35rem; }
.engine-steps li { opacity: 0.6; }
.engine-steps li[data-state='begun'] { opacity: 1; font-weight: 600; }
.engine-steps li[data-state='begun']::after { content: ' …'; }
.engine-steps li[data-state='done'] { opacity: 1; }
.engine-steps li[data-state='done']::after { content: ' ✓'; }
.engine-steps li[data-state='failed'] { opacity: 1; text-decoration: underline wavy; }
.engine-steps li[data-state='failed']::after { content: ' ✗'; }
.engine-orders { margin: 0.75rem 0; padding-left: 1.2rem; display: grid; gap: 0.35rem; overflow-wrap: anywhere; font-variant-numeric: tabular-nums; }
V62B_FILE_09
mkdir -p "$C/repo/web/src/pages"
cat > "$C/repo/web/src/pages/ghost-engine.ts" <<'V62B_FILE_10'
import '../ghost-engine.css';
import { type Address, address } from '@solana/kit';
import { type LaunchForm, type LaunchStep, FlowError, askForFees, buy, launch, launchFormProblem, paid, whatBecame } from '../../../shared/src/ghost-engine/flows.js';
import { marketAddress } from '../../../shared/src/ghost-engine/order.js';
import type { FeeTierBps } from '../../../shared/src/ghost-engine/profile.js';
import { engineLedger, engineWallet } from '../ghost-engine-wallet.js';
import {
  EngineUnavailable, PAID_PAGES, TOKEN_DECIMALS, estimate, fateWords, goodForWords, keepOrder, keptOrders, keptTerms, limitOfOneToken, noteWords, paidWords, phaseWords, priceOfOneToken, readWords, remembering, showMarket, site, typed, units,
  whyNot,
} from '../ghost-engine.js';
import { watchWallet } from '../session-bus.js';
import { mountRuntime } from '../shell.js';
import { byId, initShell, setText } from '../ui.js';
import { getSession } from '../wallet.js';

initShell('protocol');
void mountRuntime();

const mint = byId<HTMLInputElement>('engine-mint');
const side = byId<HTMLSelectElement>('engine-side');
const amount = byId<HTMLInputElement>('engine-amount');
const quoteButton = byId<HTMLButtonElement>('engine-quote');
const orderForm = byId<HTMLFormElement>('engine-order-form');
const orderButton = byId<HTMLButtonElement>('engine-order');
const launchButton = byId<HTMLButtonElement>('engine-launch');
const feesButton = byId<HTMLButtonElement>('engine-fees');
const paidButton = byId<HTMLButtonElement>('engine-paid');
/** The market that is shown, by its token address, and the amount the last estimate was for. */
let shown = '';
let estimated: bigint | null = null;
/** True while this page is sending something for the wallet in use: the wallet is not to be changed under it. */
let working = false;

const NO_WALLET = 'Unlock or connect a wallet first: the button at the top of the page.';
const hex = (bytes: Uint8Array): string => Array.from(bytes, (b) => b.toString(16).padStart(2, '0')).join('');

function unavailable(error: unknown, where: string): void {
  const words = error instanceof EngineUnavailable
    ? error.code === 'ENGINE_NOT_CONNECTED' ? 'The GHOST engine is not connected to this site. Nothing can be shown.' : error.code === 'RATE_LIMIT' ? 'Asked too often. Wait a minute.' : 'The GHOST engine did not answer.'
    : 'That is not a token address.';
  setText(where, words);
}

/** The wallet that is unlocked in this tab, for the engine's flows, or nothing. */
async function unlocked() {
  const session = await getSession().catch(() => null);
  return session ? engineWallet(session) : null;
}

/** What became of orders of the unlocked wallet, by the signature of each, as far as the last look at the ledger told. */
const fates = new Map<string, string>();

/** The orders the unlocked wallet made in this browser, each with what became of it where the ledger was looked at. */
async function paintOrders(): Promise<void> {
  const list = byId('engine-orders');
  const session = await getSession().catch(() => null);
  const orders = session ? keptOrders(localStorage, session.address) : [];
  list.replaceChildren(
    ...orders.map((order) => {
      const item = document.createElement('li');
      const fate = fates.get(order.signature);
      item.textContent = `${units(BigInt(order.lamports), 9)} SOL for ${order.mint}, at most ${limitOfOneToken(BigInt(order.limit))} SOL a token, good until slot ${order.lastSlot}${fate === undefined ? '' : `: ${fate}`}`;
      return item;
    }),
  );
  setText('engine-orders-state', !session ? 'No wallet is unlocked.' : orders.length === 0 ? 'None.' : orders.length === 1 ? 'One order.' : `${orders.length} orders.`);
}

byId<HTMLFormElement>('engine-form').addEventListener('submit', (event) => {
  event.preventDefault();
  void (async () => {
    byId('engine-facts').hidden = true;
    byId('engine-curve').hidden = true;
    byId('engine-quote-facts').hidden = true;
    orderForm.hidden = true;
    quoteButton.disabled = true;
    feesButton.disabled = true;
    paidButton.disabled = true;
    byId('engine-paid-facts').hidden = true;
    byId('engine-paid-notes').replaceChildren();
    setText('engine-paid-state', 'For the market shown above.');
    shown = '';
    estimated = null;
    setText('engine-state', 'Asking…');
    try {
      const market = await showMarket(mint.value);
      if (!market.shown) {
        setText('engine-state', market.why === 'not_open' ? 'This market is created and not open yet.' : 'The engine runs no market for this token.');
        return;
      }
      shown = mint.value.trim();
      setText('engine-state', 'Shown in steps, and rounded.');
      setText('engine-phase', phaseWords(market.phase));
      setText('engine-valuation', `${units(market.valuation, 9, 4)} SOL`);
      setText('engine-price', `${priceOfOneToken(market.valuation)} SOL`);
      setText('engine-slot', market.slot.toString());
      byId('engine-progress').style.width = `${Math.round(market.progress * 100)}%`;
      setText('engine-progress-text', market.phase === 'pool' ? 'The curve is complete.' : `About ${Math.round(market.progress * 100)}% of the way to a pool.`);
      byId('engine-facts').hidden = false;
      byId('engine-curve').hidden = false;
      quoteButton.disabled = false;
      feesButton.disabled = false;
      paidButton.disabled = false;
    } catch (error) {
      unavailable(error, 'engine-state');
    }
  })();
});

side.addEventListener('change', () => {
  const buying = side.value === 'buy';
  setText('engine-amount-label', buying ? 'You pay' : 'You sell');
  setText('engine-amount-unit', buying ? 'SOL' : 'tokens');
  byId('engine-quote-facts').hidden = true;
  orderForm.hidden = true;
  estimated = null;
});

amount.addEventListener('input', () => {
  // An order is made for the amount that was estimated, and for no other.
  orderForm.hidden = true;
  estimated = null;
});

byId<HTMLFormElement>('engine-quote-form').addEventListener('submit', (event) => {
  event.preventDefault();
  void (async () => {
    const buying = side.value === 'buy';
    const value = typed(amount.value, buying ? 9 : TOKEN_DECIMALS);
    byId('engine-quote-facts').hidden = true;
    orderForm.hidden = true;
    estimated = null;
    if (!shown || value === null) {
      setText('engine-quote-state', shown ? 'That is not an amount.' : 'Show a market first.');
      return;
    }
    setText('engine-quote-state', 'Asking…');
    try {
      const q = await estimate(shown, buying ? 'buy' : 'sell', value);
      if (!q.quoted) {
        setText('engine-quote-state', q.why === 'too_small' ? 'Too small: the service does not work for the fee of such an order.' : q.why === 'not_open' ? 'This market is not open.' : 'No order of this size can be filled at this market right now.');
        return;
      }
      setText('engine-out', buying ? `${units(q.out, TOKEN_DECIMALS)} tokens` : `${units(q.out, 9)} SOL`);
      setText('engine-fee', `${units(q.fee, 9)} SOL`);
      setText('engine-graduates', q.graduates ? `Yes. ${units(q.change, 9)} SOL of it would come back.` : 'No');
      byId('engine-quote-facts').hidden = false;
      setText('engine-quote-state', 'An estimate, made from what is shown. An order names its own limit: it is filled at the market\'s true price or not at all.');
      if (buying) {
        estimated = value;
        orderForm.hidden = false;
        setText('engine-order-state', 'A purchase with SOL from your wallet is a public order: that you made it, and for how much, anybody can see. Its limit, its last slot and the address it pays are for the service alone.');
      } else {
        setText('engine-order-state', 'A sale is paid from shielded notes and needs a proof from your wallet. This page does not make one yet.');
      }
    } catch (error) {
      unavailable(error, 'engine-quote-state');
    }
  })();
});

orderForm.addEventListener('submit', (event) => {
  event.preventDefault();
  void (async () => {
    if (!shown || estimated === null || side.value !== 'buy') {
      setText('engine-order-state', 'Estimate a purchase first.');
      return;
    }
    const wallet = await unlocked();
    if (!wallet) {
      setText('engine-order-state', NO_WALLET);
      return;
    }
    orderButton.disabled = true;
    working = true;
    setText('engine-order-state', 'Asking for the estimate once more, then your wallet signs one transaction…');
    try {
      const market: Address = address(shown);
      const goodFor = BigInt(byId<HTMLSelectElement>('engine-good-for').value);
      const done = await buy(wallet, engineLedger(), site, await site.config(), market, estimated, {
        toleranceBps: Number(byId<HTMLSelectElement>('engine-tolerance').value),
        goodForSlots: goodFor,
      });
      keepOrder(localStorage, wallet.address, {
        mint: shown,
        signature: done.signature,
        orderHash: hex(done.orderHash),
        lamports: done.lamports.toString(),
        limit: done.terms.limit.toString(),
        lastSlot: done.terms.lastSlot.toString(),
        nonce: done.terms.nonce.toString(),
        blinding: hex(done.blinding),
        madeAt: Date.now(),
      });
      setText('engine-order-state', `Your order is on the ledger. It is filled at the market's true price if that is at most ${limitOfOneToken(done.terms.limit)} SOL a token, within ${goodForWords(goodFor)} (by slot ${done.terms.lastSlot}). What it buys is paid to your shielded address.`);
      orderForm.hidden = true;
      estimated = null;
      await paintOrders();
    } catch (error) {
      setText('engine-order-state', whyNot(error));
    } finally {
      orderButton.disabled = false;
      working = false;
    }
  })();
});

const STEPS: readonly LaunchStep[] = ['token', 'market', 'address', 'opening'];

byId<HTMLFormElement>('engine-launch-form').addEventListener('submit', (event) => {
  event.preventDefault();
  void (async () => {
    const form: LaunchForm = {
      name: byId<HTMLInputElement>('engine-launch-name').value.trim(),
      symbol: byId<HTMLInputElement>('engine-launch-symbol').value.trim().toUpperCase(),
      link: byId<HTMLInputElement>('engine-launch-link').value.trim(),
      bps: Number(byId<HTMLSelectElement>('engine-launch-fee').value) as FeeTierBps,
    };
    byId('engine-launch-facts').hidden = true;
    // What will be sent is what the field shows: a symbol is capitals.
    byId<HTMLInputElement>('engine-launch-symbol').value = form.symbol;
    const problem = launchFormProblem(form);
    if (problem) {
      setText('engine-launch-state', problem);
      return;
    }
    const wallet = await unlocked();
    if (!wallet) {
      setText('engine-launch-state', NO_WALLET);
      return;
    }
    launchButton.disabled = true;
    working = true;
    byId('engine-launch-steps').hidden = false;
    for (const step of STEPS) byId(`engine-step-${step}`).dataset['state'] = 'waiting';
    setText('engine-launch-state', 'Your wallet signs three transactions, one after the other.');
    try {
      const done = await launch(wallet, engineLedger(), site, await site.config(), form, {
        progress: (step, state) => {
          byId(`engine-step-${step}`).dataset['state'] = state;
        },
      });
      setText('engine-launch-mint', done.mint);
      setText('engine-launch-market', done.market);
      byId('engine-launch-facts').hidden = false;
      setText('engine-launch-state', done.registered ? 'Launched. The market is open.' : 'Launched. The market is open. The service did not take your shielded address: it is given again when you ask for your fees.');
      mint.value = done.mint;
    } catch (error) {
      if (error instanceof FlowError && (STEPS as readonly string[]).includes(error.step)) byId(`engine-step-${error.step}`).dataset['state'] = 'failed';
      setText('engine-launch-state', whyNot(error));
    } finally {
      launchButton.disabled = false;
      working = false;
    }
  })();
});

byId<HTMLFormElement>('engine-fees-form').addEventListener('submit', (event) => {
  event.preventDefault();
  void (async () => {
    if (!shown) {
      setText('engine-fees-state', 'Show a market first.');
      return;
    }
    const wallet = await unlocked();
    if (!wallet) {
      setText('engine-fees-state', NO_WALLET);
      return;
    }
    feesButton.disabled = true;
    working = true;
    setText('engine-fees-state', 'Asking…');
    try {
      const { registered, asked } = await askForFees(wallet, site, address(shown));
      const words = asked === 'queued' ? 'Asked. The service pays the creator\'s share when it next works, in a transaction of its own.'
        : asked === 'asked_before' ? 'It was asked for already and has not been paid yet.'
        : asked === 'no_such_market' ? 'The service runs no market for this token.'
        : 'The service did not take the request.';
      setText('engine-fees-state', registered ? words : `${words} The service did not take your shielded address.`);
    } catch (error) {
      setText('engine-fees-state', whyNot(error));
    } finally {
      feesButton.disabled = false;
      working = false;
    }
  })();
});

byId<HTMLFormElement>('engine-paid-form').addEventListener('submit', (event) => {
  event.preventDefault();
  void (async () => {
    if (!shown) {
      setText('engine-paid-state', 'Show a market first.');
      return;
    }
    const wallet = await unlocked();
    if (!wallet) {
      setText('engine-paid-state', NO_WALLET);
      return;
    }
    const market = shown;
    paidButton.disabled = true;
    working = true;
    byId('engine-paid-facts').hidden = true;
    byId('engine-paid-notes').replaceChildren();
    setText('engine-paid-state', 'Reading this market\'s newest transactions from the ledger…');
    try {
      // Nothing is sent and nothing is signed: the ledger is read, and the wallet's viewing key is tried on what it holds.
      const ledger = remembering(engineLedger());
      const config = await site.config();
      const got = await paid(wallet, ledger, config, address(market), { pages: PAID_PAGES });
      // What became of the orders this browser kept for this market: each is looked for among the same transactions,
      // by the tags the service publishes what it pays that order under. Nothing more is asked of the ledger.
      const mine = keptOrders(localStorage, wallet.address).filter((order) => order.mint === market);
      if (mine.length > 0) {
        const at = await marketAddress(config.program, address(market), config.service.viewingPublicKey.toBytes());
        const kept = mine.map((order) => keptTerms(order, config.program, at, wallet.shielded));
        const told = kept.flatMap((one) => (one === null ? [] : [one]));
        const became = await whatBecame(ledger, config, address(market), told, { pages: PAID_PAGES });
        let next = 0;
        mine.forEach((order, i) => fates.set(order.signature, fateWords(kept[i] === null ? null : became.fates[next++] ?? null, became.more)));
        await paintOrders();
      }
      setText('engine-paid-tokens', `${units(got.tokens, TOKEN_DECIMALS)} tokens`);
      setText('engine-paid-sol', `${units(got.lamports, 9)} SOL`);
      setText('engine-paid-read', readWords(got));
      byId('engine-paid-notes').replaceChildren(
        ...got.notes.map((note) => {
          const item = document.createElement('li');
          item.textContent = noteWords(note, market);
          return item;
        }),
      );
      byId('engine-paid-facts').hidden = false;
      setText('engine-paid-state', paidWords(got));
    } catch (error) {
      setText('engine-paid-state', whyNot(error));
    } finally {
      paidButton.disabled = false;
      working = false;
    }
  })();
});

/** What was read for one wallet is not another's: it is taken away when the wallet changes. */
function forgetPaid(): void {
  byId('engine-paid-facts').hidden = true;
  byId('engine-paid-notes').replaceChildren();
  setText('engine-paid-state', 'For the market shown above.');
}

// The header's wallet panel asks before it changes the wallet under this page, and tells it afterwards: what is kept
// here is kept for each wallet by itself, and an estimate was made for nobody in particular.
watchWallet({
  busy: () => working,
  changed: () => {
    forgetPaid();
    fates.clear();
    return paintOrders();
  },
});
void paintOrders();
V62B_FILE_10
mkdir -p "$C/repo/docs"
cat > "$C/repo/docs/GHOST_ENGINE.md" <<'V62B_FILE_11'
# The GHOST engine in this repository

**Stage: tested on a local validator with test keys. Not deployed. Not audited. No real funds.**

This document says what the code under `shared/src/ghost-engine/`, `server/src/ghost-engine.ts` and
`web/src/ghost-engine*.ts` is, what it has been held against, and what is not there yet. It makes no claim that
anything here is ready for mainnet. The existing rails of this site are not touched by it.

## What the engine is

A GHOST market is a token sold along a curve until the curve is complete, and a pool from then on. Three things
make it different from the public native markets this site already has:

- **Its state is not readable.** The market's account holds a commitment to its state and an encrypted
  checkpoint. Nobody reads reserves off the chain.
- **Its orders are notes.** An order is a note in the shielded pool, owned by the market's address. Its limit,
  its last slot and the address it pays are inside the note.
- **A service fills the orders.** The platform runs a service that reads the orders with its viewing key, fills
  them by the rules of the launch profile, proves each fill, and pays the address the order names. The program
  accepts a fill only with a proof that the rules were kept: the price, the fee, and that the note which is paid
  is the one the order commits to.

What the public is shown of a market is one number: what the whole supply is worth at the market's price. The
service fixes it every so many slots and rounds it to a few digits. A quote is made from that number, not from
the market as it is.

## The words to use

This is **confidential, not anonymous**. Say what is hidden and what is not:

| | |
|---|---|
| Hidden from the public | A market's reserves. The limit, last slot and paying address of an order. Fills inside a step, and their order. Who was paid by a fill. |
| Public | That a deposit was made, by which wallet, and of how much: an order made by deposit names its maker and its amount. That a wallet made an order of a note it holds, and when: it pays for that transaction, though not how much the order holds. That lamports left the pool, which wallet sent them out, to which address and how many: taking lamports out names all of it. Every transaction, also one that failed. The valuation, in steps and rounded: a trade large enough moves it for everybody to see. |
| Known to the platform | Everything. The service reads every order and every state. Whoever holds its master secret can read every market it ran. |
| Known to a trader | The true price of their own fill. Somebody who trades small amounts often can follow the price as closely as they pay for. |

Do not call a GHOST market untraceable, invisible or a mixer, and do not say that a trade cannot be seen. A
trade is a transaction on a public ledger. What cannot be read off it is listed above.

## The launch profile

The same for every market, and fixed in the program and in the proofs (`shared/src/ghost-engine/profile.ts`):

- Supply 1,000,000,000 tokens, all of it on the curve at the start.
- First price: 30 SOL for the whole supply. The curve is complete at 420 SOL for the whole supply, when it has
  collected 88.576623265 SOL.
- Fee 2%, 3% or 4%, chosen once by the creator. Three tenths of every fee are the creator's, the rest the
  platform's. Fees are owed on two ledgers and are not part of any price.
- After the curve, the market is a pool of everything the curve collected. No instruction takes liquidity out.
- The creator's share of the fees goes on after graduation.

## What is in this repository

| File | What it is |
|---|---|
| `shared/src/ghost-engine/profile.ts` | The arithmetic of a market in whole numbers: a fill, a fee, the state a shown valuation stands for, a quote from a view. It decides nothing. |
| `shared/src/ghost-engine/doors.ts` | A client for the seven doors of the service. It refuses an answer it does not know, member for member. |
| `shared/src/ghost-engine/order.ts` | What a wallet builds without a proof: a market's address, an order's terms and hash, a public order (a deposit) and the commitment of the note it makes, the creation of a market and its two notes. |
| `shared/src/ghost-engine/instructions.ts` | Each of those as a whole instruction, with its accounts; both instructions of a creation from what a creator decides and draws; the opening of a market as the service hands it out; and the transaction each travels in, made with this repository's own `shared/src/tx.ts`. |
| `shared/src/ghost-engine/draw.ts` | What a wallet draws at random for an order or a creation: blindings, salts, tags, a nonce, the seed of a mint. |
| `shared/src/ghost-engine/mint.ts` | The mint of a launch as the GHOST program wants it, as four instructions its creator alone signs, the instruction of the pool that creates the pool's own account for a token, and the number the pool gave a token, read from the pool's own record. |
| `shared/src/ghost-engine/site.ts` | A client of this site's own routes to the engine, for a page and for tests. It reads every answer and takes none on trust. |
| `shared/src/ghost-engine/notes.ts` | What a wallet was paid, read from the ledger: the pool's instruction and the pool's event read from a transaction, every output marked as one to try, and the pool's SDK opening what the wallet's viewing key opens. |
| `shared/src/ghost-engine/flows.ts` | What a wallet does from beginning to end, without a browser in it: a launch (three transactions), a purchase (one public order, its limit taken from the estimate), a creator asking for her fees, a sale (one order made of a note the wallet holds, for which the wallet has the pool's prover make the proof), a purchase from inside the pool (an order to buy, made of a note of SOL the wallet holds), taking lamports out of the pool (a note of SOL the wallet holds, to an address on the ledger), reading what a market paid it, and telling what became of an order. |
| `shared/src/ghost-engine/fate.ts` | What became of an order: the tags the service publishes an order's payment under, made again from what the order's maker kept, and the transaction of the market that carries them: a fill, or a refund. |
| `shared/src/ghost-engine/spend.ts` | What a wallet makes of a note it holds. An order, which is how it sells: the notes the order makes, what is published of them, the statement the pool's SDK assembles, and the engine's instruction that carries it. And lamports that leave the pool: the same with an amount and an address in the open, and the rest a note again. It takes from outside where the note is in the pool's tree, the proof, and the owner's signature over the transaction's digest. |
| `server/src/ghost-engine.ts` | What this site passes on to the public: `/api/ghost-engine/market/:mint`, `/quote/:mint`, `/opening/:mint`, `/register`, `/claim`, `/profile`, and `/config`, which says which program and which two shielded addresses the engine is. Never the service's status, never a turn. |
| `web/src/ghost-engine-wallet.ts` | The wallet that is unlocked in a tab and the ledger behind this site's relay, as the flows take them. One code path for this site's own wallet and for a wallet extension. |
| `web/ghost-engine.html`, `web/src/pages/ghost-engine.ts` | The page: a market as the engine shows it, an estimate, and three things that sign: a launch, a purchase, and a creator asking for her fees. One thing reads and sends nothing: what the market shown has paid the wallet. It keeps the orders a wallet made in the browser's own storage. |

The service listens on its own machine and knows nobody. Four settings connect this site to it, on the machine
that runs both:

| Setting | What it is |
|---|---|
| `GHOST_ENGINE_URL` | The service's door, as `http://127.0.0.1:<port>`. |
| `GHOST_ENGINE_PROGRAM` | The address of the GHOST program. |
| `GHOST_ENGINE_SERVICE_ADDRESS` | The service's shielded address, 99 bytes in lower-case hex. The service prints it when it starts. |
| `GHOST_ENGINE_PLATFORM_ADDRESS` | The platform's shielded address, in the same form: the one the service was started with. |

Without the first, every route says that the engine is not connected, and the rest of the site is as it was.
Without the other three a page can show a market and can send nothing. All four values are public. A page signs
for the program this site names, as with any site; an order sent to another service's address is an order no
service can read.

## A launch, a purchase, a creator's fees

**A launch is three transactions, each signed by the creator alone.**

1. *The token.* The mint's account, the mint (six decimals, nobody able to freeze), the creator's own token
   account, the whole supply minted into it, and the shielded pool's own account for the token. The mint is at
   an address made from the creator's address and a seed, so no second key signs.
2. *The market, with its supply.* The instruction that creates the market and the deposit of the two notes it is
   created for, in one transaction: both or neither. Creating the market takes the ability to mint away from
   the creator, for good. A market whose supply did not arrive could never be opened, and its mint could make
   no other, so the two are never sent apart.
3. *The opening.* The service makes it, with its proof, when this site is asked for it; the creator sends it.
   An opening is good for a few slots (about thirteen seconds). One that came too late is asked for again.

Between the second and the third the creator's shielded address is given to the service, which pays her share
of the fees to an address it has been told and to no other.

**The pool has to let a launch add its token.** The shielded pool takes a token in once it holds an account of
its own for it (the pool calls it an SPL interface), which an instruction of the pool creates, once for each
mint. Who may send that instruction is a switch in the pool's configuration
(`splInterfaceCreationIsPermissionless`). Where it is off, only the pool's own authority can, and a new token
cannot be launched. A launch reads the switch before it sends anything, so that no mint is left over. This
site's `npm run doctor` reads the same switch on mainnet.

**A purchase is one transaction: a public order.** Its limit is the price of this site's estimate and a
tolerance the buyer chooses. An order is filled at the market's true price or not at all, so a limit above the
estimate costs nothing by itself. What is shown of a market is rounded down, by up to one part in a hundred:
an order with no tolerance names a limit the true price is usually above, and is not filled. That a wallet made
the order, and for how much, is public, like any deposit. Its limit, its last slot and the address it pays are
for the service alone. What it buys is paid to the buyer's shielded address as a note.

**A creator's fees** are asked for through this site and paid by the service, in a transaction of its own.

**What a wallet was paid is read from the ledger, by the wallet.** A market pays in notes of the shielded pool:
what an order bought, an order paid back, a creator's fees. An output of the engine's ring does not name its
recipient: the tag it is published with is one only the service and whoever is paid can compute, and where the
pool's own encoding carries the recipient's viewing key, the engine writes the transaction's key. So the pool's
own wallets, and an indexer that serves them, show none of these notes. `notes.ts` and `paid()` in `flows.ts`
read them like this:

1. The wallet asks a node for the newest transactions that name the market's account, a page of ten at a time,
   and for each of them as the node has it. Every fill, every opening and every payment of fees writes to that
   account, and a refund names it.
2. Each transaction is searched for a transact of the pool with the event the pool itself recorded beside it.
   The event says where in the pool's tree the outputs went. An event that anything but that transact called is
   passed over: anybody can call the pool's event instruction with bytes of their own.
3. Every output is marked as one to try, and the pool's SDK is handed the transactions with the pool's number
   for the market's token, read from the pool's own record of it. The SDK opens what the wallet's viewing key
   opens, holds each note against the commitment on the ledger, and derives its nullifier.

**An order that was not filled comes back.** When the last slot of an order has passed and nobody filled it, the
service pays it back by itself, whole, to the address the order names: the next time it has no fees to pay and no
order to fill. It goes through the engine's refund door, and `paid()` says of a note whether the transaction
that made it went through that door (`paidBack`): such a note is no payment, it is what the order held. Until the
service has had that turn, the lamports of the order are with the market's address, and nobody can move them
anywhere but back. The service pays for the refund; it takes nothing from the note.

Nothing is sent or signed, and the service is not asked. The node that is asked learns that somebody reads this
market's transactions, as anybody may. It does not learn which outputs opened. A note that is found is the
wallet's. Whether it is still unspent is said only as far as the transactions that were read go.

The two SDKs of the pool look for a wallet's outputs in different ways: the one for JavaScript by the tag an
output is published with, the one for Rust by the viewing key in the output's bytes. `notes.ts` sets both, so
that either reads what it is handed.

## What it has been held against

The engine is tested by gates: scripts that build it, run a scenario on a local validator, and keep what the run
left. The tests in `tests/ghost-engine-*.test.ts` read such a run where `GHOST_ENGINE_RUN` says it is. The run
holds test keys and is never part of this repository; without it those tests say that they were skipped.

Against the run of the engine gate V62A:

- **The doors.** Every question the run asked at the service's doors is the question this repository's client
  sends, byte for byte, and every answer the service gave is read without loss: 94 questions, and 10 things that
  were no question.
- **The arithmetic.** Every quote the service gave from a view the run's script shows is the quote computed
  here, on the curve and in the pool, before and after a step ended.
- **The keys.** The keys of the run's ten test wallets, derived here from their seeds, are the keys the run
  derived.
- **Public orders.** Every public order of the run is built here again from what its maker knew, and is the
  instruction the run sent, byte for byte. Every body the run's deposits carried for the service is opened here
  with the service's test key.
- **Creating a market.** For each of the run's three markets, the instruction that creates it and the deposit of
  its two notes are built here again, byte for byte.
- **The accounts.** For every public order, every creation and every deposit of a supply, the instruction built
  here names the program and the accounts the run's transaction named, in the same order, each with what may be
  done to it. Every opening the service handed out at its door is the instruction the run's creator sent. The
  run's transactions are read for this with `decompileMessage` of `shared/src/tx.ts`: this repository's reader
  of version 1 messages reads what the engine's Rust code wrote.
- **The notes** (`tests/ghost-engine-notes.test.ts`). Every transact of the run's ring, 32 of them, is read
  here from the bytes the run kept, and its outputs are the leaves the run wrote down, each in its place. Then
  each of the run's ten test wallets reads them with the pool's SDK for JavaScript and its own viewing key. What
  it finds is what the same wallet found with the pool's SDK for Rust when the run ended: the same 27 notes, of
  the same tokens under the pool's numbers, at the same places in the tree, the same 21 of them unspent. Left as
  the ring made them, the same transactions hold nothing for anybody. A note whose number the registry does not
  hold is left out, and the number is said. Five transactions of the run went through the engine's refund door,
  four with their payload and one with a stage, two of them sent by the service and three for their makers.
  `paid()`, reading all 32 a page at a time, says of the five notes they made that they are orders paid back,
  and of no other note of the run.

- **What became of an order** (`tests/ghost-engine-notes.test.ts`). The service publishes every note it pays an
  order, in a fill or in a refund, under a tag: 31 bytes of SHA-256 over its own words, the 25 bytes of the
  order's terms, the 99 bytes of the address the order pays and the commitment of the order's note, after a zero
  byte. The run made eighteen orders, ten public and eight of notes. For each, the tags are made here from what
  its maker knew, and they stand on the notes of the one transaction that spent the order's note -- thirteen
  fills, one of them sent on by a stranger, and five refunds, three of them by the makers themselves -- and
  nowhere else. Read only as far as the transaction before that one, each order reads as waiting, or as lapsed
  where its last slot had passed. The note of each public order is made again from the lamports, the terms and
  the blinding its maker kept, and it is the run's. A tag in a transaction that did not go through the engine's
  market door or its refund door, or that failed, is no payment, and neither is a copy of a tag in a later
  transaction: the oldest one counts.
- **Lamports that leave the pool** (`tests/ghost-engine-spend.test.ts`, `tests/ghost-engine-flows.test.ts`). The
  engine's runs took no note out, so there are no bytes of a run to hold this against. On paper it is held
  against itself: the amount and the address are in what the owner signs, so that another amount or another
  address is another digest; the instruction has the accounts of an order made of a note and two more. That
  the pool takes it, moves exactly the lamports it names, and fails it when either was changed, is shown on a
  ledger.
- **The door for a wallet's own notes** (`tests/ghost-engine-exits.test.ts`). The run sent eight changed copies
  of two of its orders through the engine's door for a wallet's own notes, each before its order. Three name a
  public transfer of a token. Three have an output written as a note of the pool's default ring. One names a
  public transfer of a lamport, and one has an output that only looks so written. The engine's program refused
  the first six and handed the last two to the pool, which failed them: the proof each carries is its order's.
  Read here from the bytes the run kept (`atTheDoor` in `tests/ghost-engine-exits.ts`), each copy ends as the
  run says it ended; and none of the eight orders the run made of notes is one the program refuses.
- **Orders made of notes** (`tests/ghost-engine-spend.test.ts`). The run made eight orders of notes its wallets
  held: five purchases with lamports, three sales. Each is stated here again from what its maker knew: the note
  that is spent and its nullifier, the notes that are made, the tags, the hash of the private transaction, the
  accounts. With the run's own proof and the run's own encrypted bytes put in, the instruction built here is the
  run's, byte for byte. What is encrypted cannot be compared: a salt is drawn for it each time. That the service
  opens what is encrypted here is shown on a ledger, where it fills a sale made here. Where `GHOST_ENGINE_PROVER`
  names the pool's prover, each of the eight statements is proved again: asked for from here as a wallet would
  ask, through its maker's own key holder, which puts her nullifier secret in. The pool's prover answers only
  for a statement its circuit accepts, and the instruction that carries its answer has to be the run's but for
  the proof. Nothing here verifies such a proof: that is the pool's program's to do, on a ledger.

And on a ledger (`tests/ghost-engine-ledger.test.ts`). A local validator started from the accounts and the three
programs the run started from is a ledger at the point where the run began. There this repository's code does
again what the run did before its first market opened, and places the run's public orders: 21 transactions, 16
of them with an instruction built here (3 creations, 3 deposits of a supply, 10 public orders) and 5 with one
taken from the run (the ring's registration and activation, a stranger's deposit, two fundings). Each is put
into a transaction of version 1 by `shared/src/tx.ts`, signed with the run's test wallet and sent. After each
creation the market's account is the run's, byte for byte but for the slot it was created in. After each
deposit the pool's tree is the run's, byte for byte but for the slot of its newest root. For each public order
the pool holds the lamports and its maker paid them and the fee. No proof and no service are needed for any of
this: nothing in it spends a note.

And with the service (`tests/ghost-engine-service.test.ts`). On a second ledger of that kind the engine's service
runs as a process of its own, built from the run's sources, with this site's routes in front of its door. This
repository's code creates a market the run does not have, with a fee the run did not give it and with what it
draws itself, and deposits its supply. It asks this site for the opening, which the service makes, and sends it
as the creator. It asks this site what a purchase would get, and makes two public orders; the service fills
both. The creator gives this site her shielded address and asks for her share of the fees; the service pays it.
What the service shows of the market after each fill, in steps and rounded, is what `profile.ts` computes: the
estimate from what is shown, the fill from the market as it is. The service makes every proof; this repository's
code makes none.

One thing this showed that a page has to know: the service pays a creator's share only to an address it has
been told. The market's account holds a commitment to that address and no more. A creator registers her
shielded address with the service (`POST /api/ghost-engine/register`) before she asks for her share. A launch
through `flows.ts` does it unasked.

And the flows themselves, on a third ledger (`tests/ghost-engine-launch.test.ts`). That ledger is the one the run
starts with but for one switch: its pool lets anybody add a token, as the pool's own tooling sets a pool up
(`tests/ghost-engine-pool.ts` changes that one byte of the pool's configuration). The run's pool has numbered
three tokens, so a token launched there gets the number 5. On it the flows a page runs are run with the service
beside them:

- a wallet the run gave no market launches a token from nothing, in three transactions: afterwards nobody can
  mint, the whole supply is in the pool's own account for the token, which the launch created, and the market is
  shown at 30 SOL;
- a wallet that holds a shielded keypair, as this site's own wallet does, buys; and a wallet that holds only
  what a wallet extension gives a page, keys derived from one signature, buys. The limit of each order is this
  site's estimate and a tolerance. The service fills both, and what it shows afterwards is what `profile.ts`
  computes. The two kinds of wallet come to the same keys: the same address, the same order byte for byte;
- an order with no tolerance, good for sixty slots, is left alone, because the market's true price is above its
  limit, and the price does not move;
- the creator asks for her fees and the service pays them;
- the last slot of the order that was left alone passes, and the service pays it back by itself: its maker finds
  one note of lamports, all the order held, which `paid()` says is an order paid back;
- the first buyer sells half of what she bought, with `sell()`: an order made of her note. Her wallet states the
  transaction, signs its digest, has the pool's prover make the proof, and pays for it; the service fills the
  order, and she finds the rest of her note and a note of lamports for exactly what `profile.ts` computes the
  fill to give. What is shown goes down;
- she sells the rest, and this time her wallet hands the proof on with one bit turned. A node tries a
  transaction before it sends it on, and the pool's program fails this one there: nothing is sent, it costs her
  nothing, and the rest is still hers;
- she takes half of what the sale brought out of the pool, with `takeOut()`, to her own address: one
  transaction, which she alone signs. Her wallet holds the lamports, less the fee and what the pool takes, and
  the rest is a note of hers again. Then she takes that rest out whole, to an address that held nothing: no
  note is made, and the address holds exactly what left;
- the maker of the order that was paid back takes it out. First twice with something between his wallet and
  the ledger that changes the transaction after it was proved: once to take a lamport more, once to pay another
  address. The pool's program fails both, and nothing leaves. Then as it was proved, and it gets through;
- the creator takes her fees out;
- the second buyer, whose wallet holds only what a wallet extension gives a page, sells her whole note, which
  makes no rest; the service fills the order, and she takes out all that it brought. With that, every lamport
  the market paid these wallets in notes stands on the ledger again;
- the first buyer sells half of what she has left, and buys again with half of what that brings, with
  `buyWithNote()`: an order to buy, made of the note of SOL the sale brought. Nothing of it moves in the open,
  and all it costs her wallet is the fee of the transaction and what the pool takes. The service fills both;
- every order that was made, seven of them, is told what became of it with `whatBecame()`, from its tags alone:
  six filled, and the one that was left alone paid back, each in the transaction in which its maker found the
  note. Before that, the order that was left alone read as waiting while it could be filled, and as lapsed
  when its last slot had passed;
- the first buyer tries to take her tokens out of the engine's ring, in the two ways the pool would let her
  (`tests/ghost-engine-exits.ts` builds them, with the pool's SDK and nothing of this site's flows). In the
  open: half of a note of hers, paid to her own token account. And with nothing in the open: half of the note
  made a note of the pool's default ring, for another wallet. The engine's program fails both when the node
  tries them, the first with its error 7405 and the second with 7406. Nothing is sent, no token account is
  made, her notes are as they were, and the pool's account for the token holds the whole supply;
- a second launch is taken up again from its token, by its creator and by nobody else;
- each wallet reads what the market paid it. Each buyer finds one note of the launched token, for exactly what
  `profile.ts` computes its fill to give, under the pool's number 5. The creator finds one note of lamports,
  for exactly the fees the two fills owe her. While her order is good, the maker of the order that was left
  alone finds nothing, and so does everybody else in the same transactions. The service read the pool's number from the pool's record when
  it read that the market was created: a note that named any other number would not have been found.

On the first ledger, whose pool has the switch off, the same launch is refused before anything is signed.

And on a fourth ledger, what the engine let through before (`tests/ghost-engine-before.test.ts`). That ledger is
the third but for its engine: the program of revision 6 stands where the run's stands. A token is launched and
bought there, and the buyer takes the same two ways. Each either lands, or the pool's prover makes no proof of
it, and the test says which. Where the first lands, half of what she bought is in an ordinary token account of
her wallet, and the pool's account for the token holds that much less. Where the second lands, nothing moved
in the open, and another wallet reads a note that names no ring: from there the engine's program has no say.

On paper (`tests/ghost-engine-mint.test.ts`, `tests/ghost-engine-flows.test.ts`): the four instructions of a mint
byte for byte where the token program fixes them; the pool's instruction with the accounts the pool reads; the
three mints, the pool's accounts and the pool's switch read from what the run starts with; and every way a flow
ends when a ledger refuses a transaction, fails it, or never confirms it, and when this site has no opening
yet, hands out one that came too late, or hands out one that asks for a signature that is not the creator's.
And for the reading (`tests/ghost-engine-notes.test.ts`, `-flows`, `-http`): the pool's transact read from what
the pool's own SDK writes, for every kind of circuit the pool names, and nothing read from bytes that are cut
short or a byte too long; which event belongs to which transact, and that a forged one is passed over; a node's
answer read as a transaction; a market's history read a page at a time, back to a slot or to a number of pages;
and that this site's relay passes on what the wallet asks, a page being as long as the relay serves.

The page itself was pressed by a browser once, where this was written and not by any test here: a headless
Chrome on the page served by `vite`, with this site's own wallet made in the tab, on a local ledger with the
service. A launch, an estimate, an order, the service's fill and the creator's fees went through. No test in
this repository runs a browser, and no wallet extension has signed anything of this yet.

The run was made with the pool's Rust SDK, version 0.10.0. What is built here is built with the JavaScript SDK
this repository pins, `@heliuslabs/spr` 0.9.0-alpha. That the two agree on every one of those bytes is what
these tests show. Eight things come from the SDK's `internal` module, which may change without notice: the codec
of a deposit into a ring, the hash of bytes as the pool's circuits take it, the nullifier key that is nobody's,
for the accounts of a deposit into a ring `depositAccounts`, `depositLayout` and `ringAuthAddress`, and for a
transaction a wallet makes of its own note `assemble` and `authorizeHiddenOwner`. The SDK is pinned to one exact
version, and the tests fail if any of the eight moves. To have a proof made, the tests take two things more
from the SDK: the client of the pool's prover (`ProverClient`, from `internal`) and the key holder that puts
the wallet's nullifier secret into what is asked (`LocalKeys`, from `wallet`).

## What is not here

- **Selling from the page.** `sell()` is in `flows.ts` and was run on a ledger, by a test. The page does not
  offer it. A sale needs two things a browser does not have by itself: where the note is in the pool's tree,
  which the pool's indexer hands out, and the pool's proof, which the pool's prover makes. This site has no
  route to either yet. In the tests the tree is read from the local ledger whole, which no browser could do on a
  real network, and the proof is made by a prover on the same machine. Whoever makes the proof is handed all of
  the note that is spent and of the notes it becomes -- owner, token, amount, blinding -- and the secret the
  wallet's nullifiers are made of. A nullifier is made of a note's commitment, its blinding and that secret: so
  the prover can tell when the rest it saw made is spent, wherever that is proved, and the same of any other
  note of the wallet whose blinding it learns. It cannot spend with what it is handed: the statement carries the
  wallet's signature, and the key that signs is not handed over. The pool's SDK refuses to ask a prover that is
  not on the same machine unless it is given the means to attest an enclave (its `tee` option). Where the
  prover runs, and who runs it, has to be decided before a page sells.
- **Buying from inside the pool, from the page.** `buyWithNote()` is in `flows.ts` and was run on a ledger, by
  a test: an order to buy made of a note of SOL, the same transaction as a sale. The page does not offer it,
  for the reasons it does not sell.
- **What became of an order made of a note, on the page.** The page tells what became of the orders it kept,
  and it keeps the public orders it makes. It makes no order of a note yet, so it keeps none. `whatBecame()`
  tells an order of either kind, from its terms and the commitment of its note.
- **Paying an order back from the wallet.** The service pays back an order that was not filled by its last
  slot, by itself, when it next has nothing else to do; `paid()` finds the note and says that it is one. A maker
  can also build that transaction herself, with a proof of the refund relation. Nothing here makes that proof:
  if the service is not running, the lamports of an order that was not filled stay in its note until it is.
  The page keeps what paying an order back will need in the browser's own storage.
- **Taking lamports out from the page.** `takeOut()` is in `flows.ts` and was run on a ledger, by a test. The
  page does not offer it, for the reasons it does not sell: a note's place in the tree and a proof are needed,
  and this site has a route to neither.
- **Taking tokens out of the pool.** It is decided that the tokens of a launch stay in the pool, and since its
  revision 7 the engine's program holds to it. What leaves here is lamports. The engine's door for a wallet's
  own notes refuses a transaction that names a public transfer of a token, and one with an output written as a
  note of the pool's default ring: such a note is spent with no signature of the engine's program, and the pool
  pays it out wherever its owner says. Nothing in this site's flows builds either; the tests build both, to
  show that they are refused. Three things follow from how the door tells:
  - Tokens can still change hands inside the engine's ring. One holder can pay another holder's shielded
    address in tokens, with no market and no fee: the door does not see who owns a note. Closing that would
    take a proof of the market's rules for a wallet's own transaction too, which is another design.
  - SOL in the engine's ring cannot become a note of the pool's default ring either: the door does not see
    which token a note holds. SOL leaves as lamports, in the open.
  - A token that is no launch's, deposited into the engine's ring, cannot be taken out again. Nothing here
    makes such a deposit.
- **Somebody else paying for a wallet's transaction.** The wallet that holds the note pays for its sale and for
  taking lamports out, so the ledger shows which wallet did it. What it is taken out to, and how much, cannot
  be changed by whoever pays: that was tried. Nothing here pays for another wallet.
- **Every note of a wallet, wherever it is.** The reading goes by market: a wallet looks at the transactions of
  a market it names. Nothing here finds a wallet's notes across all markets. That needs a list of the engine's
  markets, which is not here either, or an indexer that hands out the ring's transactions.
- **Whether a note is unspent, for certain.** A note is said to be spent when one of the transactions that were
  read spent it. A note that some transaction outside them spent is still shown as held. A sale is such a
  transaction: it names no market, so the market's history does not hold it, and `paid()` reads it only where
  it is told which transactions were the wallet's own (`own`). A wallet that does not say so is shown a note it
  sold from as still held. Before a page sells, the reading has to ask the ledger for each note's nullifier.
- **A long history.** One look reads a market's newest fifty transactions, one question to the relay for each.
  A market with more than that between an order and its fill shows nothing for that order, and says that it did
  not read further. The page does not yet read back from the order's own slot, which `paid()` can.
- **A wallet extension.** The flows take a wallet extension's keys by the same code as this site's own, and a
  test runs them with keys derived from a signature as an extension's are. No extension has signed a
  transaction of this in a browser. An opening is good for about thirteen seconds: a wallet that takes longer
  to approve it misses it, and the page asks for another.
- **A deposit into a trader's own shielded balance in the ring.** The run's two fundings are taken from the run
  as they were. A wallet that funds itself has to find its note again afterwards, and that belongs with the
  orders from shielded notes.
- **A market list.** The page shows the market of a token address somebody types in. Nothing here lists the
  engine's markets.
- **A deployed program, a ring the pool's governance has activated, a service on a real network.** None exists.
  The program id in the tests is 32 bytes nobody holds a key for.
- **An independent review and a production proving setup.** The engine's proofs are made with test keys that
  anybody can forge. Until that is replaced by a real setup and the relations, the program and the service have
  been reviewed by somebody else, nothing here may hold real funds.

## Running the tests

```bash
npm test -- tests/ghost-engine                                   # what needs no run of the engine
GHOST_ENGINE_RUN=/path/to/tokens-stay-v62a.XXXXXX npm test -- tests/ghost-engine   # all of it but the ledger
```

The ledger test also needs `GHOST_ENGINE_LEDGER`, the address of a local validator that was started anew from
that run's accounts and programs. The test with the service needs such a validator too, and the service built
from the run's sources (`GHOST_ENGINE_SERVICE`), a copy of the run's folder of the market relation
(`GHOST_ENGINE_RELATION`) and one of its folder of the refund relation (`GHOST_ENGINE_REFUND`), a folder for the
service's work (`GHOST_ENGINE_SERVICE_HOME`), and the pool's prover running where the engine's runs expect it.
The launch test needs the same service and relations, a folder of its own (`GHOST_ENGINE_LAUNCH_HOME`), the
address of the pool's prover as the pool's SDK takes one (`GHOST_ENGINE_PROVER`, `http://127.0.0.1:3001` for the
local one; the tests on paper take it too, and ask nobody where it is not set), and a third validator
(`GHOST_ENGINE_OPEN_LEDGER`) started from the run's accounts with the pool's switch on:

```bash
cp -r /path/to/tokens-stay-v62a.XXXXXX/genesis/validator-accounts /path/to/accounts
GHOST_ENGINE_RUN=/path/to/tokens-stay-v62a.XXXXXX npx tsx tests/ghost-engine-pool.ts /path/to/accounts
```

The test of what the engine let through before needs a fourth validator (`GHOST_ENGINE_BEFORE_LEDGER`), started
from the same accounts with the engine's program of revision 6 in the place of the run's, and a folder of its
own (`GHOST_ENGINE_BEFORE_HOME`).

The gate that delivered this code builds and starts all of it and stops it again; its script shows the
commands.
V62B_FILE_11
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-run.ts" <<'V62B_FILE_12'
/**
 * A run of the GHOST engine, for the tests that hold the launchpad's code
 * against it.
 *
 * The engine is tested by gates that run it on a local validator and keep
 * what the run left: the script of the run with every answer of the service,
 * what was asked at its doors, every instruction as it was sent. Such a
 * folder is a candidate. It holds test keys and test data and is never part
 * of this repository: the tests read it where `GHOST_ENGINE_RUN` says it is,
 * and say that they were skipped where it says nothing.
 */
import { createHash } from 'node:crypto';
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';

/** Where the candidate is, if the tests were told. */
export const RUN: string | undefined = process.env['GHOST_ENGINE_RUN'] || undefined;

/**
 * In place of the address of the pool's prover, for a ledger whose pool program was built for a machine that has
 * none: such a program takes the hash of the public statement where the first point of a proof stands, and checks
 * that it is the hash of the statement the transaction makes. The released pool program refuses it.
 */
export const STAND_IN_PROVER = 'stand-in';

/** Why the tests that need a run were skipped. */
export const NO_RUN = 'GHOST_ENGINE_RUN does not name a passed candidate of the engine gate (V62A)';

export const hex = (bytes: Uint8Array): string => Buffer.from(bytes).toString('hex');
export const unhex = (text: string): Uint8Array => new Uint8Array(Buffer.from(text, 'hex'));
export const same = (a: Uint8Array, b: Uint8Array): boolean => a.length === b.length && a.every((x, i) => x === b[i]);

function run(): string {
  if (!RUN || !existsSync(join(RUN, 'evidence', 'v62a-results.sha256'))) throw new Error(NO_RUN);
  return RUN;
}

/** One line of the run's script: what was done or asked, and what the service answered. */
export interface ScriptLine {
  readonly slot: bigint;
  readonly kind: string;
  readonly name: string;
  readonly detail: Readonly<Record<string, string>>;
  readonly said: string;
  readonly answer: Readonly<Record<string, string>>;
}

const pairs = (text: string): Record<string, string> => Object.fromEntries(text.split(' ').filter((p) => p.includes('=')).map((p) => [p.slice(0, p.indexOf('=')), p.slice(p.indexOf('=') + 1)]));

/** The script of the run, line by line. */
export function script(): ScriptLine[] {
  return readFileSync(join(run(), 'snapshots', 'script.tsv'), 'utf8').split('\n').filter(Boolean).map((line) => {
    const f = line.split('\t');
    const answer = f[5] ?? '';
    return { slot: BigInt(f[1] ?? '0'), kind: f[2] ?? '', name: f[3] ?? '', detail: pairs(f[4] ?? ''), said: answer.split(' ')[0] ?? '', answer: pairs(answer) };
  });
}

/** The data of an instruction of the run, by the name the script gives its transaction. */
export function instructionData(name: string): Uint8Array {
  const folder = join(run(), 'snapshots');
  const file = readdirSync(folder).find((f) => /^\d{3}-/.test(f) && f.slice(4) === `${name}.ix.bin`);
  if (!file) throw new Error(`the run has no instruction ${name}`);
  return new Uint8Array(readFileSync(join(folder, file)));
}

/** The data of the instruction of a transaction of the run that failed on the ledger, by the name the script gives it. */
export function refusedInstructionData(name: string): Uint8Array {
  const file = join(run(), 'snapshots', `refused-${name}.ix.bin`);
  if (!existsSync(file)) throw new Error(`the run has no refused instruction ${name}`);
  return new Uint8Array(readFileSync(file));
}

/** A transaction of the run that failed on the ledger: its name, its slot, the wallet that paid for it, and the error it ended with as the ledger writes it. */
export interface Refusal {
  readonly name: string;
  readonly slot: bigint;
  readonly signer: string;
  readonly error: string;
}

/** Every transaction of the run that failed on the ledger, in the order they were sent. */
export function refusals(): Refusal[] {
  return readFileSync(join(run(), 'snapshots', 'refusals.tsv'), 'utf8').split('\n').filter(Boolean).map((line) => {
    const f = line.split('\t');
    return { name: f[0] ?? '', slot: BigInt(f[1] ?? '0'), signer: f[2] ?? '', error: f[3] ?? '' };
  });
}

/** A transaction of the run as it was signed: its message, and the signature of the one wallet that signed it. */
export interface SignedTransaction {
  /** The name of its file in the run, without what tells its kind. */
  readonly file: string;
  readonly message: Uint8Array;
  readonly signature: Uint8Array;
}

const signed = (folder: string, file: string): SignedTransaction => {
  const bytes = new Uint8Array(readFileSync(join(folder, file)));
  return { file: file.slice(0, -'.tx.bin'.length), message: bytes.subarray(0, bytes.length - 64), signature: bytes.subarray(bytes.length - 64) };
};

/** Every transaction the run signed, whether the ledger took it, refused it, or never saw it. */
export function transactions(): SignedTransaction[] {
  const folder = join(run(), 'snapshots');
  return readdirSync(folder).filter((f) => f.endsWith('.tx.bin')).sort().map((f) => signed(folder, f));
}

/** The transaction the run sent under a name of its script, with one instruction and no stage. */
export function transaction(name: string): SignedTransaction {
  const folder = join(run(), 'snapshots');
  const file = readdirSync(folder).find((f) => /^\d{3}-/.test(f) && f.slice(4) === `${name}.tx.bin`);
  if (!file) throw new Error(`the run has no transaction ${name}`);
  return signed(folder, file);
}

/**
 * An account of the run's ledger as it was after a transaction of the run: `market` is the account of the market
 * the transaction names first, `tree` the first tree of the pool.
 */
export function accountAfter(name: string, kind: 'market' | 'tree'): Uint8Array {
  const folder = join(run(), 'snapshots');
  const file = readdirSync(folder).find((f) => /^\d{3}-/.test(f) && f.slice(4) === `${name}.${kind}.bin`);
  if (!file) throw new Error(`the run kept no ${kind} account after ${name}`);
  return new Uint8Array(readFileSync(join(folder, file)));
}

/** The account of the ring as the run's registration left it: registered, not yet active. */
export function ringAsRegistered(): Uint8Array {
  return new Uint8Array(readFileSync(join(run(), 'snapshots', 'registration.ring.bin')));
}

/** What `butForSlot` found. */
export interface ButForSlot {
  /** The account is the run's but for the slot in it. */
  readonly same: boolean;
  /** In how many places it holds that slot: one, unless more were allowed and found. */
  readonly places: number;
  /** Why it is not the same, if it is not. */
  readonly why?: string;
}

/**
 * Is an account of another ledger the run's account but for a slot? The run's account holds, at `at`, the slot
 * something landed in on the run's ledger; the other holds there the slot it landed in on its own, `slot`. Every
 * other byte has to be the run's. With `further`, the account may hold that same slot in more places, eight
 * bytes each, wherever they are: each must hold the run's slot in the run's account and `slot` in the other.
 * Anything else that differs is a difference.
 */
export function butForSlot(got: Uint8Array, want: Uint8Array, at: number, slot: bigint, further = false): ButForSlot {
  const u64 = (b: Uint8Array, from: number): bigint => (from < 0 || from + 8 > b.length ? -1n : Buffer.from(b.subarray(from, from + 8)).readBigUInt64LE());
  if (got.length !== want.length) return { same: false, places: 0, why: `it has ${got.length} bytes, the run's ${want.length}` };
  if (u64(got, at) !== slot) return { same: false, places: 0, why: `it holds ${u64(got, at)} where its slot is, not ${slot}` };
  const there = u64(want, at);
  let differing: number[] = [];
  for (let i = 0; i < got.length; i++) if (got[i] !== want[i] && (i < at || i >= at + 8)) differing.push(i);
  let places = 1;
  while (further && differing.length > 0) {
    const first = differing[0] ?? 0;
    const start = [0, 1, 2, 3, 4, 5, 6, 7].map((back) => first - back).find((from) => u64(want, from) === there && u64(got, from) === slot);
    if (start === undefined) break;
    differing = differing.filter((i) => i < start || i >= start + 8);
    places += 1;
  }
  return differing.length === 0 ? { same: true, places } : { same: false, places, why: `byte ${differing[0]} is not the run's, and ${differing.length - 1} more` };
}

/** An account the run's ledger starts with. */
export interface StartingAccount {
  readonly address: Uint8Array;
  readonly owner: Uint8Array;
  readonly lamports: bigint;
  readonly data: Uint8Array;
}

/** The accounts the run's ledger starts with, as the run wrote them down: the pool's with its registry of the three tokens, the wallets', the three mints'. */
export function startingAccounts(): StartingAccount[] {
  return readFileSync(join(run(), 'genesis', 'accounts.tsv'), 'utf8').split('\n').filter(Boolean).map((line) => {
    const f = line.split('\t');
    return { address: unhex(f[0] ?? ''), owner: unhex(f[1] ?? ''), lamports: BigInt(f[2] ?? '0'), data: f[3] === '-' ? new Uint8Array() : unhex(f[3] ?? '') };
  });
}

/** A leaf of the pool's tree as the run wrote it down: its place, the transaction that made it, whose it is, which token, how much, and its commitment. */
export interface Leaf {
  readonly leaf: bigint;
  readonly transaction: string;
  readonly owner: string;
  readonly asset: string;
  readonly amount: bigint;
  /** The commitment the pool appended, in hex. */
  readonly hash: string;
  /** Its blinding and its nullifier, in hex, as the run's test knew them: what only its owner and whoever made it know. */
  readonly blinding: string;
  readonly nullifier: string;
  /** What the run calls it: an order, a market's reserve, what an order was paid, change, a refund. */
  readonly what: string;
}

/** Every leaf of the pool's tree at the end of the run, in the order of the tree. */
export function leaves(): Leaf[] {
  return readFileSync(join(run(), 'snapshots', 'notes.tsv'), 'utf8').split('\n').filter(Boolean).map((line) => {
    const f = line.split('\t');
    return { leaf: BigInt(f[0] ?? '0'), transaction: f[1] ?? '', owner: f[2] ?? '', asset: f[3] ?? '', amount: BigInt(f[4] ?? '0'), hash: f[7] ?? '', blinding: f[5] ?? '', nullifier: f[8] ?? '', what: f[9] ?? '' };
  });
}

/** A note a wallet of the run found when it read the ring with the pool's SDK for Rust, its own viewing key tried on every output. */
export interface FoundNote {
  readonly wallet: string;
  readonly leaf: bigint;
  readonly asset: string;
  /** The pool's number for the token, as the note names it. */
  readonly number: bigint;
  readonly amount: bigint;
  readonly hash: string;
  readonly unspent: boolean;
}

/** What every wallet of the run found at the end of the run. */
export function walletScan(): FoundNote[] {
  return readFileSync(join(run(), 'snapshots', 'wallet-scan.tsv'), 'utf8').split('\n').filter(Boolean).map((line) => {
    const f = line.split('\t');
    return { wallet: f[0] ?? '', leaf: BigInt(f[1] ?? '0'), asset: f[2] ?? '', number: BigInt(f[3] ?? '0'), amount: BigInt(f[4] ?? '0'), hash: f[5] ?? '', unspent: f[6] === '1' };
  });
}

/** Where a transaction of the run landed: its slot, its signature, and which wallet of the run paid for it. */
export function landed(name: string): { readonly slot: bigint; readonly signature: Uint8Array; readonly payer: string } {
  const line = readFileSync(join(run(), 'snapshots', 'instructions.tsv'), 'utf8').split('\n').map((l) => l.split('\t')).find((f) => f[2] === name);
  if (!line) throw new Error(`the run sent no transaction ${name}`);
  return { slot: BigInt(line[1] ?? '0'), signature: unhex(line[11] ?? ''), payer: line[3] ?? '' };
}

/**
 * The data of the pool's transact in every transaction of the run's ring that the ledger took, in the order they
 * landed, without the byte that names the instruction. A door carries it after its application proof, whether
 * the door's payload came with it or was staged before; an order made of shielded notes carries it after two
 * bytes. `first` is the first byte of the engine's own instruction in that transaction, as the run sent it: it
 * names the door, or the order.
 */
export function ringTransacts(): { readonly name: string; readonly data: Uint8Array; readonly first: number }[] {
  const folder = join(run(), 'snapshots');
  const out: { at: string; name: string; data: Uint8Array; first: number }[] = [];
  for (const file of readdirSync(folder)) {
    const door = /^(\d{3})-(.+)\.payload\.bin$/.exec(file);
    const plain = /^(\d{3})-([a-z0-9_]+)\.ix\.bin$/.exec(file);
    if (door) {
      const sent = new Uint8Array(readFileSync(join(folder, `${door[1]}-${door[2]}.ix.bin`)));
      out.push({ at: door[1] ?? '', name: door[2] ?? '', data: new Uint8Array(readFileSync(join(folder, file))).subarray(256), first: sent[0] ?? -1 });
    } else if (plain) {
      const data = new Uint8Array(readFileSync(join(folder, file)));
      if (data[0] === 3 && data[1] === 19) out.push({ at: plain[1] ?? '', name: plain[2] ?? '', data: data.subarray(2), first: 3 });
    }
  }
  return out.sort((a, b) => a.at.localeCompare(b.at)).map(({ name, data, first }) => ({ name, data, first }));
}

/** The public keys of the run's test wallets: the Solana address, the owner hash, the viewing key, the nullifier key. */
export function roles(): Readonly<Record<string, { readonly solana: string; readonly ownerHash: string; readonly viewing: string; readonly nullifier: string }>> {
  return Object.fromEntries(readFileSync(join(run(), 'fixtures', 'roles.txt'), 'utf8').trim().split('\n').map((l) => l.split(' ')).map((f) => [f[0] ?? '', { solana: f[1] ?? '', ownerHash: f[2] ?? '', viewing: f[3] ?? '', nullifier: f[4] ?? '' }]));
}

/** The seed of the run's test service: derived from the test master secret, which is no secret. */
export function serviceSeed(): Uint8Array {
  const master = unhex((readFileSync(join(run(), 'fixtures', 'master.txt'), 'utf8').trim().split(/\s+/)[0] ?? ''));
  return new Uint8Array(createHash('sha256').update(Buffer.from('GHOST V50A service identity')).update(master).digest());
}

const harness = (): string => readFileSync(join(run(), 'host', 'tests', 'signed_service.rs'), 'utf8');

/** The seeds of the run's test wallets, as its test source names them: 32 equal bytes each. */
export function walletSeeds(): Readonly<Record<string, Uint8Array>> {
  const list = /const ROLES:\[\(&str,u8\);\d+\]=\[(.*?)\];/s.exec(harness())?.[1] ?? '';
  return Object.fromEntries([...list.matchAll(/\("([a-z]+)",(\d+)\)/g)].map((m) => [m[1] ?? '', new Uint8Array(32).fill(Number(m[2]))]));
}

/** The markets of the run, as its test source names them. */
export function markets(): Readonly<Record<string, { readonly bps: number; readonly mint: Uint8Array; readonly name: string; readonly symbol: string; readonly link: string }>> {
  const list = /const MARKETS:.*?=\[(.*?)\];/s.exec(harness())?.[1] ?? '';
  return Object.fromEntries([...list.matchAll(/\("([a-z0-9]+)",(\d+),\[(\d+);32\],"([^"]*)","([^"]*)","([^"]*)"\)/g)].map((m) => [m[1] ?? '', { bps: Number(m[2]), mint: new Uint8Array(32).fill(Number(m[3])), name: m[4] ?? '', symbol: m[5] ?? '', link: m[6] ?? '' }]));
}

/** A number the run's test derives from a label and a count, as its test source does: for what a wallet would draw at random. */
export function fixtureBytes(label: string, n: bigint): Uint8Array {
  const count = Buffer.alloc(8);
  count.writeBigUInt64LE(n);
  const out = new Uint8Array(createHash('sha256').update(Buffer.from('GHOST V50A fixture')).update(Buffer.from(label)).update(count).digest());
  out[0] = 0;
  return out;
}

/** One exchange at a door of the run: what was sent and what came back. `status` 0: the caller got no answer. */
export interface Exchange {
  readonly copy: string;
  readonly method: string;
  readonly door: string;
  readonly body: string;
  /** What was sent was no question: the name the run gives it. */
  readonly notAQuestion?: string;
  readonly status: number;
  readonly answer: string;
}

/** Everything that was asked at the doors of the run's copies of the service, in order. */
export function exchanges(): Exchange[] {
  const out: Exchange[] = [];
  const folder = join(run(), 'evidence');
  for (const file of readdirSync(folder).filter((f) => /^door-[a-z]+\.txt$/.test(f)).sort()) {
    const copy = file.slice(5, -4);
    const asked = new Map<string, { method: string; door: string; body: string; notAQuestion?: string }>();
    for (const line of readFileSync(join(folder, file), 'utf8').split('\n')) {
      if (line.startsWith('@')) {
        asked.clear();
        continue;
      }
      const question = /^> (\d+) (GET|POST) (\/[a-z]+) (.*)$/.exec(line);
      const none = /^> (\d+) ! (\S+)/.exec(line);
      const answer = /^< (\d+) (?:(\d{3}) (.*)|-)$/.exec(line);
      if (question) asked.set(question[1] ?? '', { method: question[2] ?? '', door: question[3] ?? '', body: question[4] ?? '' });
      else if (none) asked.set(none[1] ?? '', { method: '', door: '', body: '', notAQuestion: none[2] ?? '' });
      else if (answer) {
        const q = asked.get(answer[1] ?? '');
        if (!q) throw new Error(`${file}: an answer without its question: ${line.slice(0, 60)}`);
        out.push({ copy, ...q, status: Number(answer[2] ?? 0), answer: answer[3] ?? '' });
        asked.delete(answer[1] ?? '');
      } else if (line !== '') throw new Error(`${file}: a line that is neither a question nor an answer: ${line.slice(0, 60)}`);
    }
  }
  return out;
}
V62B_FILE_12
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-profile.test.ts" <<'V62B_FILE_13'
/**
 * The arithmetic of a GHOST market, held against itself and against a run of
 * the engine: every quote the run's service gave from a view that is in the
 * run's script is the quote computed here.
 */
import { describe, expect, it } from 'vitest';
import {
  FEE_TIERS_BPS, GRADUATION_QUOTE, GRADUATION_VALUATION, START_VALUATION, SUPPLY, type MarketView, type Phase,
  ceilFee, curveProgress, fill, grossFor, lamportsPerToken, openingState, quoteOfView, roundedDown, stateOfView, valuationOf, wholeRoot,
} from '../shared/src/ghost-engine/profile.js';
import { NO_RUN, RUN, markets, script } from './ghost-engine-run.js';

const SOL = 1_000_000_000n;

describe('the launch profile', () => {
  it('opens every market at 30 SOL for the supply', () => {
    expect(valuationOf(openingState())).toBe(START_VALUATION);
    expect(curveProgress({ phase: 'curve', valuation: START_VALUATION })).toBe(0);
  });

  it('rounds a fee up and finds the payment that leaves an amount after it', () => {
    expect(ceilFee(1n, 200n)).toBe(1n);
    expect(ceilFee(10_000n, 200n)).toBe(200n);
    expect(ceilFee(10_001n, 200n)).toBe(201n);
    for (const bps of FEE_TIERS_BPS) {
      for (const need of [1n, 999n, SOL, GRADUATION_QUOTE]) {
        const gross = grossFor(need, BigInt(bps));
        if (gross !== null) expect(gross - ceilFee(gross, BigInt(bps))).toBe(need);
      }
    }
  });

  it('takes whole roots', () => {
    for (const n of [0n, 1n, 2n, 3n, 4n, 15n, 16n, 17n, 10n ** 30n, 10n ** 30n + 1n, (1n << 127n) - 1n]) {
      const r = wholeRoot(n);
      expect(r * r <= n && (r + 1n) * (r + 1n) > n).toBe(true);
    }
  });

  it('completes the curve with no more of an order than completes it, and becomes a pool worth 420 SOL', () => {
    for (const bps of FEE_TIERS_BPS) {
      const all = fill(openingState(), BigInt(bps), 'buy', 1000n * SOL);
      expect(all).not.toBeNull();
      if (all === null) continue;
      expect(all.graduates).toBe(true);
      expect(all.next.phase).toBe('pool');
      expect(all.next.quote).toBe(GRADUATION_QUOTE);
      expect(all.change).toBeGreaterThan(0n);
      expect(1000n * SOL - all.change - all.fee).toBe(GRADUATION_QUOTE);
      const worth = valuationOf(all.next);
      expect(worth <= GRADUATION_VALUATION && worth > GRADUATION_VALUATION - 1000n).toBe(true);
      // The fee: three tenths to the creator, rounded down; the rest to the platform.
      expect(all.next.creator).toBe((all.fee * 3n) / 10n);
      expect(all.next.platform + all.next.creator).toBe(all.fee);
    }
  });

  it('refuses a buy on the curve that would leave change without completing it, and a fill of nothing', () => {
    expect(fill(openingState(), 200n, 'buy', 0n)).toBeNull();
    expect(fill(openingState(), 200n, 'sell', 1n)).toBeNull();
    const some = fill(openingState(), 200n, 'buy', SOL);
    expect(some?.change).toBe(0n);
    expect(some?.graduates).toBe(false);
  });

  it('never lets a fill lower the product of the two sides, and keeps to a limit', () => {
    let state = openingState();
    for (const [side, amount] of [['buy', 3n * SOL], ['buy', 7n * SOL + 1n], ['sell', 10_000_000_000_000n], ['buy', 500_000_000n], ['sell', 123_456_789_012n]] as const) {
      const f = fill(state, 300n, side, amount);
      expect(f).not.toBeNull();
      if (f === null) continue;
      // The price a fill reports is the least limit a buy accepts and the greatest a sale accepts.
      expect(fill(state, 300n, side, amount, f.price)).not.toBeNull();
      expect(fill(state, 300n, side, amount, side === 'buy' ? f.price - 1n : f.price + 1n)).toBeNull();
      state = f.next;
    }
    expect(state.platform + state.creator).toBeGreaterThan(0n);
  });

  it('finds for a valuation the state that has it, on the curve and in the pool', () => {
    for (const phase of ['curve', 'pool'] as Phase[]) {
      for (const valuation of [START_VALUATION, 33_700_000_000n, 100n * SOL, 419_000_000_000n, GRADUATION_VALUATION - 1n]) {
        const state = stateOfView({ phase, valuation });
        const again = valuationOf(state);
        // The state stands on whole numbers: its valuation is the view's but for what the rounding of a reserve moves it.
        expect(again > (valuation * 999_999n) / 1_000_000n && again < (valuation * 1_000_001n) / 1_000_000n).toBe(true);
        expect(state.platform + state.creator).toBe(0n);
      }
    }
    expect(stateOfView({ phase: 'curve', valuation: START_VALUATION })).toEqual(openingState());
  });

  it('rounds a valuation down to so many digits', () => {
    expect(roundedDown(419_999_999_999n, 3)).toBe(419_000_000_000n);
    expect(roundedDown(33_712_345_678n, 3)).toBe(33_700_000_000n);
    expect(roundedDown(999n, 3)).toBe(999n);
    expect(roundedDown(1_000n, 3)).toBe(1_000n);
    expect(roundedDown(123_456n, 0)).toBe(123_456n);
  });

  it('says what a token costs and how far a curve is', () => {
    expect(lamportsPerToken({ phase: 'curve', valuation: START_VALUATION }, 6)).toBe(30n);
    expect(curveProgress({ phase: 'pool', valuation: 500n * SOL })).toBe(1);
    const half = curveProgress({ phase: 'curve', valuation: 200n * SOL });
    expect(half > 0 && half < 1).toBe(true);
  });
});

describe.skipIf(!RUN)('the launch profile against a run of the engine', () => {
  it('computes every quote the service gave from a view the script shows', () => {
    const lines = script();
    const fees = markets();
    const LEAST_FEE = 30_000n;
    // What a copy of the service showed of each market, as its answers to /market say. A copy that shows markets in
    // steps answers a quote from the same view. Copies that show a market as it is are left out: their quotes are
    // made from a state the script does not hold.
    const life = new Map<string, { digits: string; step: bigint }>();
    const view = new Map<string, { of: bigint; view: MarketView }>();
    const count = { computed: 0, curve: 0, pool: 0, stepEnded: 0 };
    for (const l of lines) {
      if (l.kind === 'spawn') {
        life.set(l.name, { digits: l.detail['digits'] ?? '0', step: BigInt(l.detail['step'] ?? '1') });
        for (const k of [...view.keys()]) if (k.startsWith(`${l.name} `)) view.delete(k);
        continue;
      }
      const copy = life.get(l.name);
      if ((l.kind !== 'market' && l.kind !== 'quote') || !copy || copy.digits === '0') continue;
      const market = l.detail['market'] ?? '';
      if (l.kind === 'market') {
        if (l.said === 'MARKET') view.set(`${l.name} ${market}`, { of: BigInt(l.answer['slot'] ?? '0'), view: { phase: l.answer['phase'] as Phase, valuation: BigInt(l.answer['valuation'] ?? '0') } });
        continue;
      }
      const shown = view.get(`${l.name} ${market}`);
      if (l.said !== 'QUOTE' || !shown) continue;
      // What is shown moves only when a step ends, and an answer to /market names the slot at which its step began.
      // The slot of a line of the script was asked for after the answer was given: the service had been told no
      // newer one. So a quote whose line is still in the step of the view shown before it was made from that view.
      // A quote asked for after that step ended may have been made from the next view, which the script does not
      // hold: it is counted, and left out. How the questions of a run fall on the slots is the run's timing.
      if (l.slot >= shown.of + copy.step) {
        count.stepEnded += 1;
        continue;
      }
      const bps = fees[market]?.bps;
      expect(bps).toBeDefined();
      const q = quoteOfView(shown.view, BigInt(bps ?? 0), l.detail['side'] === '1' ? 'buy' : 'sell', BigInt(l.detail['amount'] ?? '0'), LEAST_FEE);
      expect(q.quoted ? `QUOTE out=${q.out} fee=${q.fee} price=${q.price} change=${q.change} graduates=${q.graduates ? 1 : 0}` : `NO-QUOTE ${q.why}`)
        .toBe(`QUOTE out=${l.answer['out']} fee=${l.answer['fee']} price=${l.answer['price']} change=${l.answer['change']} graduates=${l.answer['graduates']}`);
      count.computed += 1;
      count[shown.view.phase] += 1;
    }
    // The run asks a copy that shows in steps for five quotes on markets it has shown: two in a pool, three on a
    // curve, before and after a step ends. Three of them the run itself holds inside the step of their view.
    expect(count.computed + count.stepEnded).toBeGreaterThanOrEqual(5);
    expect(count.computed).toBeGreaterThanOrEqual(3);
    console.log(`profile: ${count.computed} quotes of the run computed here from the view each was made from (${count.curve} on a curve, ${count.pool} in a pool); ${count.stepEnded} left out because a step had ended since their view was shown`);
  });
});

if (!RUN) describe('the launch profile against a run of the engine', () => {
  it.skip(NO_RUN, () => {});
});
V62B_FILE_13
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-doors.test.ts" <<'V62B_FILE_14'
/**
 * The client of the service's doors, held against a run of the engine: every
 * question the run asked is the question this client sends, byte for byte,
 * and every answer the run's service gave is read by this client without
 * loss.
 */
import { describe, expect, it } from 'vitest';
import { DoorError, QUESTIONS, ghostDoors, isHex32, readClaim, readMarket, readOpening, readQuote, readRegister, readStatus, readWork } from '../shared/src/ghost-engine/doors.js';
import { type Exchange, NO_RUN, RUN, exchanges } from './ghost-engine-run.js';

/** A service that says what the run's service said: one exchange, and what the client sent for it. */
function replay(e: Exchange, sent: { method?: string; url?: string; body?: string }): typeof fetch {
  return (async (url: string | URL | Request, init?: RequestInit) => {
    sent.method = init?.method ?? 'GET';
    sent.url = String(url);
    sent.body = typeof init?.body === 'string' ? init.body : '';
    if (e.status === 0) throw new TypeError('the connection was closed');
    return new Response(e.answer, { status: e.status, headers: { 'content-type': 'application/json' } });
  }) as typeof fetch;
}

/** The answer as text again, member for member in the order the service gives them. */
function again(door: string, answer: unknown): string {
  const text = (o: Record<string, unknown>): string => JSON.stringify(Object.fromEntries(Object.entries(o).map(([k, v]) => [k, typeof v === 'bigint' ? v.toString() : v])));
  if (door === '/status') {
    const s = answer as ReturnType<typeof readStatus>;
    return text({ said: 'STATUS', read: s.read, leaves: s.leaves, markets: s.markets, open: s.open, orders: s.orders, unread: s.unread, addresses: s.addresses, asked: s.asked, set_aside: s.setAside, pool_proofs: s.poolProofs, wallet: s.wallet });
  }
  if (door === '/market') {
    const m = answer as ReturnType<typeof readMarket>;
    return m.shown ? text({ said: 'MARKET', slot: m.slot, phase: m.phase, valuation: m.valuation }) : text({ said: 'NO-MARKET', why: m.why });
  }
  if (door === '/quote') {
    const q = answer as ReturnType<typeof readQuote>;
    return q.quoted ? text({ said: 'QUOTE', out: q.out, fee: q.fee, price: q.price, change: q.change, graduates: q.graduates ? '1' : '0' }) : text({ said: 'NO-QUOTE', why: q.why });
  }
  if (door === '/register') {
    const r = answer as ReturnType<typeof readRegister>;
    return r.registered ? text({ said: 'REGISTERED', orders_read: r.ordersRead }) : text({ said: 'NOT-AN-ADDRESS' });
  }
  if (door === '/claim') return text({ said: { queued: 'QUEUED', asked_before: 'ASKED-BEFORE', no_such_ledger: 'NO-SUCH-LEDGER', no_such_market: 'NO-SUCH-MARKET' }[answer as ReturnType<typeof readClaim>] });
  if (door === '/opening') {
    const o = answer as ReturnType<typeof readOpening>;
    return o.ready ? JSON.stringify({ said: 'OPENING', instructions: o.instructions.map((i) => ({ program: i.program, data: i.data, accounts: i.accounts })) }) : text({ said: 'NOT-READY', why: o.why });
  }
  return text({ said: 'WORKED', turn: answer });
}
/** The same JSON, whatever order its members stand in. */
const sorted = (text: string): unknown => {
  const order = (v: unknown): unknown => (Array.isArray(v) ? v.map(order) : v && typeof v === 'object' ? Object.fromEntries(Object.entries(v as object).sort(([a], [b]) => a.localeCompare(b)).map(([k, x]) => [k, order(x)])) : v);
  return order(JSON.parse(text));
};

describe('the doors of the service', () => {
  it('asks each door the way the service expects', () => {
    const mint = '47'.repeat(32);
    expect(QUESTIONS.status()).toEqual(['GET', '/status', undefined]);
    expect(QUESTIONS.market(mint)).toEqual(['POST', '/market', `{"market":"${mint}"}`]);
    expect(QUESTIONS.quote(mint, 'buy', 1_000_000_000n)).toEqual(['POST', '/quote', `{"market":"${mint}","side":"buy","amount":"1000000000"}`]);
    expect(QUESTIONS.claim(mint, 'creator')).toEqual(['POST', '/claim', `{"market":"${mint}","ledger":"creator"}`]);
    expect(QUESTIONS.work()).toEqual(['POST', '/work', '{}']);
    expect(isHex32('ab'.repeat(32)) && !isHex32('AB'.repeat(32)) && !isHex32(mint.slice(2))).toBe(true);
  });

  it('refuses an answer it does not know, member for member', () => {
    expect(() => readMarket({ said: 'MARKET', slot: '192', phase: 'curve' })).toThrow(DoorError);
    expect(() => readMarket({ said: 'MARKET', slot: '192', phase: 'moon', valuation: '1' })).toThrow(DoorError);
    expect(() => readMarket({ said: 'MARKET', slot: 192, phase: 'curve', valuation: '1' })).toThrow(DoorError);
    expect(() => readMarket({ said: 'MARKET', slot: '192', phase: 'curve', valuation: '1', more: 'x' })).toThrow(DoorError);
    expect(() => readQuote({ said: 'QUOTE', out: '-1', fee: '1', price: '1', change: '0', graduates: '0' })).toThrow(DoorError);
    expect(() => readQuote({ said: 'NO-QUOTE', why: 'because' })).toThrow(DoorError);
    expect(() => readStatus({ said: 'STATUS', read: '1' })).toThrow(DoorError);
    expect(() => readClaim({ said: 'PAID' })).toThrow(DoorError);
    expect(() => readOpening({ said: 'OPENING', instructions: [] })).toThrow(DoorError);
    expect(() => readOpening({ said: 'OPENING', instructions: [{ program: 'zz', data: '', accounts: [] }] })).toThrow(DoorError);
    expect(() => readWork({ said: 'WORKED' })).toThrow(DoorError);
    expect(readMarket({ said: 'NO-MARKET', why: 'not_open' })).toEqual({ shown: false, why: 'not_open' });
  });

  it('says so when the service does not answer, or answers as no door does', async () => {
    const down = ghostDoors({ baseUrl: 'http://127.0.0.1:9', fetch: (async () => { throw new TypeError('refused'); }) as typeof fetch });
    await expect(down.status()).rejects.toMatchObject({ name: 'DoorError', status: 0 });
    const odd = ghostDoors({ baseUrl: 'http://127.0.0.1:9', fetch: (async () => new Response('<html>', { status: 200 })) as typeof fetch });
    await expect(odd.status()).rejects.toMatchObject({ name: 'DoorError', status: 200 });
    const full = ghostDoors({ baseUrl: 'http://127.0.0.1:9/', fetch: (async () => new Response('{"said":"NOT-NOW"}', { status: 503 })) as typeof fetch });
    await expect(full.work()).rejects.toMatchObject({ name: 'DoorError', status: 503, said: 'NOT-NOW' });
    expect(() => ghostDoors({ baseUrl: 'http://127.0.0.1:9/status' })).toThrow(TypeError);
  });
});

describe.skipIf(!RUN)('the doors of the service against a run of the engine', () => {
  it('sends every question of the run as the run sent it, and reads every answer the service gave', async () => {
    const all = exchanges();
    const count = { asked: 0, answered: 0, unanswered: 0, turnedAway: 0, notTyped: 0 };
    const doors = new Set<string>();
    for (const e of all) {
      const sent: { method?: string; url?: string; body?: string } = {};
      const client = ghostDoors({ baseUrl: 'http://127.0.0.1:1', fetch: replay(e, sent) });
      if (e.notAQuestion !== undefined) {
        // What is no question is answered by the door alone: a status that is not 200, and one word.
        expect(e.status).not.toBe(200);
        await expect(client.status()).rejects.toMatchObject({ name: 'DoorError', status: e.status, said: (JSON.parse(e.answer) as { said: string }).said });
        count.turnedAway += 1;
        continue;
      }
      count.asked += 1;
      doors.add(`${e.method} ${e.door}`);
      const q = e.body === '' ? {} : (JSON.parse(e.body) as Record<string, string>);
      // A question this client cannot ask, because it asks only what has a meaning: its answer is still read.
      const typed = !(e.door === '/quote' && (!['buy', 'sell'].includes(q['side'] ?? '') || !/^(0|[1-9][0-9]*)$/.test(q['amount'] ?? ''))) && !(e.door === '/claim' && !['creator', 'platform'].includes(q['ledger'] ?? ''));
      let call: (() => Promise<unknown>) | undefined;
      if (e.door === '/status') call = () => client.status();
      else if (e.door === '/market') call = () => client.market(q['market'] ?? '');
      else if (e.door === '/quote') call = () => client.quote(q['market'] ?? '', q['side'] as 'buy' | 'sell', BigInt(q['amount'] ?? '0'));
      else if (e.door === '/register') call = () => client.register(q['address'] ?? '');
      else if (e.door === '/claim') call = () => client.claim(q['market'] ?? '', q['ledger'] as 'creator' | 'platform');
      else if (e.door === '/opening') call = () => client.opening(q['market'] ?? '');
      else if (e.door === '/work') call = () => client.work();
      expect(call, `a door this client does not know: ${e.door}`).toBeDefined();
      if (!typed) {
        const o = JSON.parse(e.answer) as Record<string, unknown>;
        expect(sorted(again(e.door, e.door === '/quote' ? readQuote(o) : readClaim(o)))).toEqual(sorted(e.answer));
        count.notTyped += 1;
        continue;
      }
      if (e.status === 0) {
        await expect(call?.()).rejects.toMatchObject({ name: 'DoorError', status: 0 });
        count.unanswered += 1;
      } else {
        expect(e.status).toBe(200);
        const answer = await call?.();
        expect(sorted(again(e.door, answer))).toEqual(sorted(e.answer));
        count.answered += 1;
      }
      expect(`${sent.method} ${sent.url} ${sent.body}`).toBe(`${e.method} http://127.0.0.1:1${e.door} ${e.body}`);
    }
    // All seven doors were asked in the run, and every exchange is accounted for here.
    expect([...doors].sort()).toEqual(['GET /status', 'POST /claim', 'POST /market', 'POST /opening', 'POST /quote', 'POST /register', 'POST /work']);
    expect(count.asked).toBe(count.answered + count.unanswered + count.notTyped);
    expect(count.answered).toBeGreaterThanOrEqual(80);
    expect(count.turnedAway).toBeGreaterThanOrEqual(10);
    expect(count.unanswered).toBeGreaterThanOrEqual(3);
    console.log(`doors: ${count.asked} questions of the run (${count.answered} answered and read, ${count.unanswered} that got no answer, ${count.notTyped} this client cannot ask), ${count.turnedAway} things that were no question`);
  });
});

if (!RUN) describe('the doors of the service against a run of the engine', () => {
  it.skip(NO_RUN, () => {});
});
V62B_FILE_14
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-order.test.ts" <<'V62B_FILE_15'
/**
 * The orders and the market creation a wallet builds with this repository's
 * code, held against a run of the engine: every instruction of that kind the
 * run sent is built here again from what its maker knew, byte for byte, and
 * every body the run's deposits carried is opened here with the service's
 * test key.
 *
 * The run was made with the pool's Rust SDK. What is built here is built with
 * the JavaScript SDK this repository pins. That the two agree on every byte
 * is what this file shows; it is not a given.
 */
import { address, getAddressDecoder } from '@solana/kit';
import { decodeRingDepositInstructionData } from '@heliuslabs/spr/internal';
import { ShieldedKeypair, SigningKey, X25519PublicKey, initializePoseidon } from '@heliuslabs/spr/keypair';
import { beforeAll, describe, expect, it } from 'vitest';
import { SUPPLY } from '../shared/src/ghost-engine/profile.js';
import {
  ADDRESS_BYTES, SOL_ASSET, TERMS_BYTES, type MarketAddress, type OrderTerms,
  createMarketData, creationDeposit, depositNoteHash, marketAddress, orderBody, orderHash, publicOrder, readTerms, ringElement, termsBytes,
} from '../shared/src/ghost-engine/order.js';
import { NO_RUN, RUN, fixtureBytes, hex, instructionData, markets, roles, same, script, serviceSeed, unhex, walletSeeds } from './ghost-engine-run.js';

/** The GHOST program of the engine's test runs: 32 bytes that are no key of anybody's. */
const PROGRAM = getAddressDecoder().decode(new Uint8Array(32).fill(84));
const keypair = (seed: Uint8Array): ShieldedKeypair => ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(seed as never));

beforeAll(async () => {
  await initializePoseidon();
});

describe('an order', () => {
  it('carries its terms in 25 bytes and reads them back', () => {
    const pay = keypair(new Uint8Array(32).fill(7)).shieldedAddress();
    const terms: OrderTerms = { side: 'sell', limit: 31_540_817n, lastSlot: 1_000_000n, nonce: 0xfeed_beef_0123_4567n, pay };
    const bytes = termsBytes(terms);
    expect(bytes.length).toBe(TERMS_BYTES);
    expect(hex(bytes)).toBe('02' + '5146e10100000000' + '40420f0000000000' + '67452301efbeedfe');
    expect(readTerms(bytes, pay)).toEqual(terms);
    expect(readTerms(bytes.subarray(1), pay)).toBeNull();
    expect(readTerms(Uint8Array.of(3, ...bytes.subarray(1)), pay)).toBeNull();
    const body = orderBody(new Uint8Array(32), terms);
    expect(body.length).toBe(32 + TERMS_BYTES + ADDRESS_BYTES);
    expect(same(body.subarray(32 + TERMS_BYTES), pay.toBytes())).toBe(true);
    // Another address to pay is another order.
    expect(same(orderHash(terms), orderHash({ ...terms, pay: keypair(new Uint8Array(32).fill(8)).shieldedAddress() }))).toBe(false);
    expect(same(orderHash(terms), orderHash({ ...terms, nonce: terms.nonce + 1n }))).toBe(false);
  });

  it('is refused where it could not be an order', async () => {
    const maker = keypair(new Uint8Array(32).fill(7));
    const market = await marketAddress(PROGRAM, address('So11111111111111111111111111111111111111112'), maker.viewingPublicKey().toBytes());
    const terms: OrderTerms = { side: 'buy', limit: 1n, lastSlot: 1n, nonce: 1n, pay: maker.shieldedAddress() };
    const ok = { market, terms, lamports: 1n, blinding: new Uint8Array(32), salt: new Uint8Array(16), viewTag: new Uint8Array(32) };
    expect(publicOrder(maker, ok).data[0]).toBe(2);
    expect(() => publicOrder(maker, { ...ok, terms: { ...terms, side: 'sell' } })).toThrow(RangeError);
    expect(() => publicOrder(maker, { ...ok, lamports: 0n })).toThrow(RangeError);
    expect(() => publicOrder(maker, { ...ok, blinding: new Uint8Array(32).fill(1) })).toThrow(RangeError);
    expect(() => publicOrder(maker, { ...ok, salt: new Uint8Array(15) })).toThrow(RangeError);
    expect(() => termsBytes({ ...terms, limit: 1n << 64n })).toThrow(RangeError);
  });
});

describe.skipIf(!RUN)('orders and markets against a run of the engine', () => {
  const service = (): ShieldedKeypair => keypair(serviceSeed());
  const marketOf = async (label: string): Promise<MarketAddress> => marketAddress(PROGRAM, getAddressDecoder().decode(markets()[label]?.mint ?? new Uint8Array(32)), service().viewingPublicKey().toBytes());

  it('derives the keys the run derived', () => {
    const public_ = roles();
    const seeds = { ...walletSeeds(), service: serviceSeed() };
    expect(Object.keys(seeds).length).toBeGreaterThanOrEqual(10);
    for (const [name, seed] of Object.entries(seeds)) {
      const keys = keypair(seed);
      expect(hex(keys.shieldedAddress().ownerHash()), name).toBe(public_[name]?.ownerHash);
      expect(hex(keys.viewingPublicKey().toBytes()), name).toBe(public_[name]?.viewing);
      expect(hex(keys.nullifierPublicKey()), name).toBe(public_[name]?.nullifier);
    }
  });

  it('builds every public order of the run again, byte for byte', async () => {
    const seeds = walletSeeds();
    const key = service();
    let built = 0;
    for (const line of script().filter((l) => l.kind === 'public')) {
      const sent = instructionData(line.name);
      expect([sent[0], sent[1]]).toEqual([2, 18]);
      const entry = decodeRingDepositInstructionData(sent.subarray(2)).deposits[0];
      expect(entry).toBeDefined();
      if (!entry) continue;
      const maker = keypair(seeds[line.detail['maker'] ?? ''] ?? new Uint8Array(32));
      const market = await marketOf(line.detail['market'] ?? '');
      // What the service reads: the blinding, the terms, the address to pay.
      const body = key.decryptRingDeposit(entry.encrypted.ciphertext, X25519PublicKey.fromBytes(entry.encrypted.txViewingPublicKey), entry.encrypted.salt);
      const terms: OrderTerms = { side: line.detail['side'] === '1' ? 'buy' : 'sell', limit: BigInt(line.detail['limit'] ?? '0'), lastSlot: BigInt(line.detail['expiry'] ?? '0'), nonce: BigInt(line.detail['nonce'] ?? '0'), pay: maker.shieldedAddress() };
      expect(hex(body.subarray(32)), line.name).toBe(hex(orderBody(new Uint8Array(32), terms).subarray(32)));
      // What its maker builds, from her own keys, the terms, and what she drew: the blinding, the salt, the tag.
      const again = publicOrder(maker, { market, terms, lamports: BigInt(line.detail['amount'] ?? '0'), blinding: body.subarray(0, 32), salt: entry.encrypted.salt, viewTag: entry.viewTag });
      expect(hex(again.orderHash), line.name).toBe(hex(entry.ringDataHash));
      expect(hex(again.data), line.name).toBe(hex(sent));
      built += 1;
    }
    expect(built).toBeGreaterThanOrEqual(10);
  });

  it('opens every body the deposits of the run carried for the service', async () => {
    const key = service();
    let entries = 0;
    const lengths = new Map<number, number>();
    for (const line of script().filter((l) => ['public', 'supply', 'junk'].includes(l.kind))) {
      const sent = instructionData(line.name);
      if (sent[0] !== 2 || sent[1] !== 18) continue;
      for (const entry of decodeRingDepositInstructionData(sent.subarray(2)).deposits) {
        if (entry.encrypted.ciphertext.length === 0) continue;
        const body = key.decryptRingDeposit(entry.encrypted.ciphertext, X25519PublicKey.fromBytes(entry.encrypted.txViewingPublicKey), entry.encrypted.salt);
        lengths.set(body.length, (lengths.get(body.length) ?? 0) + 1);
        entries += 1;
      }
    }
    expect(entries).toBeGreaterThanOrEqual(16);
    expect(lengths.get(32) ?? 0).toBeGreaterThanOrEqual(6);
    expect(lengths.get(32 + TERMS_BYTES + ADDRESS_BYTES) ?? 0).toBeGreaterThanOrEqual(10);
  });

  it('creates every market of the run again, byte for byte: the instruction and the two notes', async () => {
    const public_ = roles();
    const creator = keypair(walletSeeds()['creator'] ?? new Uint8Array(32));
    const key = service();
    const ring = ringElement(PROGRAM);
    let created = 0;
    for (const [index, [label, m]] of Object.entries(markets()).entries()) {
      const market = await marketOf(label);
      // The two notes, as the run deposited them: the supply and one lamport, each with its blinding as its body.
      const sent = instructionData(`supply_${label}`);
      const recorded = decodeRingDepositInstructionData(sent.subarray(2));
      expect(recorded.deposits.map((d) => [d.assetIndex, d.amount])).toEqual([[1, SUPPLY], [0, 1n]]);
      const blindings = recorded.deposits.map((d) => key.decryptRingDeposit(d.encrypted.ciphertext, X25519PublicKey.fromBytes(d.encrypted.txViewingPublicKey), d.encrypted.salt));
      const bump = recorded.assets[1]?.kind === 'spl' ? recorded.assets[1].splInterfaceBump : -1;
      const n = BigInt(2 * index);
      const note = (i: 0 | 1) => ({ blinding: blindings[i] ?? new Uint8Array(0), context: fixtureBytes('creation-context', n + BigInt(i)), salt: fixtureBytes('creation-salt', n + BigInt(i)).subarray(16), viewTag: fixtureBytes('creation-tag', n + BigInt(i)) });
      expect(hex(creationDeposit(creator, market, SUPPLY, bump, [note(0), note(1)])), label).toBe(hex(sent));
      // The instruction that creates the market names the hash of its first state and those two notes.
      const notes = [depositNoteHash(ring, m.mint, SUPPLY, new Uint8Array(32), recorded.deposits[0]?.ownerUtxoHash ?? new Uint8Array(0)), depositNoteHash(ring, SOL_ASSET, 1n, new Uint8Array(32), recorded.deposits[1]?.ownerUtxoHash ?? new Uint8Array(0))] as const;
      const data = createMarketData({ config: { market, ring, bps: m.bps, creatorOwnerHash: unhex(public_['creator']?.ownerHash ?? ''), platformOwnerHash: unhex(public_['platform']?.ownerHash ?? '') }, notes, name: m.name, symbol: m.symbol, link: m.link });
      expect(hex(data), label).toBe(hex(instructionData(`create_${label}`)));
      created += 1;
    }
    expect(created).toBe(3);
  });
});

if (!RUN) describe('orders and markets against a run of the engine', () => {
  it.skip(NO_RUN, () => {});
});
V62B_FILE_15
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-http.test.ts" <<'V62B_FILE_16'
/**
 * What this site passes on of the GHOST engine, over real HTTP: the five
 * things the public may ask, and nothing of what is for whoever runs the
 * service.
 */
import { ShieldedKeypair, SigningKey, initializePoseidon } from '@heliuslabs/spr/keypair';
import { getAddressDecoder } from '@solana/kit';
import express from 'express';
import type { AddressInfo } from 'node:net';
import { describe, expect, it } from 'vitest';
import { type GhostEngineOptions, ghostEngineRouter } from '../server/src/ghost-engine.js';
import { RateLimiter } from '../server/src/http.js';
import { checkCall } from '../server/src/proxy.js';
import { HISTORY_PAGE } from '../shared/src/ghost-engine/flows.js';
import { DoorError, type GhostDoors } from '../shared/src/ghost-engine/doors.js';
import { EngineUnavailable, engineSite } from '../shared/src/ghost-engine/site.js';

const MINT = 'ab'.repeat(32);

/** A service that answers as the engine's service does, and counts what it was asked. */
function service(asked: string[]): GhostDoors {
  return {
    status: async () => { asked.push('status'); throw new Error('nobody may ask this through the site'); },
    work: async () => { asked.push('work'); throw new Error('nobody may ask this through the site'); },
    market: async (mint) => { asked.push(`market ${mint}`); return mint === MINT ? { shown: true, slot: 288n, phase: 'curve', valuation: 33_700_000_000n } : { shown: false, why: 'no_such_market' }; },
    quote: async (mint, side, amount) => { asked.push(`quote ${mint} ${side} ${amount}`); return amount < 2_000_000n ? { quoted: false, why: 'too_small' } : { quoted: true, out: 28_271_009_510_088n, fee: 20_000_000n, price: 35_371_925n, change: 0n, graduates: false }; },
    register: async (address) => { asked.push(`register ${address.length}`); return { registered: true, ordersRead: 3n }; },
    claim: async (mint, ledger) => { asked.push(`claim ${mint} ${ledger}`); return 'queued'; },
    opening: async (mint) => { asked.push(`opening ${mint}`); return { ready: false, why: 'the_market_is_open' }; },
  };
}

async function withServer(doors: GhostDoors | undefined, run: (url: string) => Promise<void>, url?: string, engine?: GhostEngineOptions['engine']) {
  const app = express();
  app.use('/api/ghost-engine', ghostEngineRouter(url, new RateLimiter(), { ...(doors ? { doors } : {}), ...(engine ? { engine } : {}) }));
  const server = app.listen(0, '127.0.0.1');
  try {
    await new Promise<void>((resolve, reject) => { server.once('listening', resolve); server.once('error', reject); });
    await run(`http://127.0.0.1:${(server.address() as AddressInfo).port}/api/ghost-engine`);
  } finally {
    await new Promise<void>((resolve, reject) => server.close((error) => (error ? reject(error) : resolve())));
  }
}

describe('the GHOST engine over this site', () => {
  it('says that the engine is not connected when it is not, and still says what the launch profile is', async () => {
    await withServer(undefined, async (url) => {
      const market = await fetch(`${url}/market/${MINT}`);
      expect(market.status).toBe(503);
      expect(((await market.json()) as { error: { code: string } }).error.code).toBe('ENGINE_NOT_CONNECTED');
      const profile = await fetch(`${url}/profile`);
      expect(profile.status).toBe(200);
      expect(await profile.json()).toEqual({ supply: '1000000000000000', startValuation: '30000000000', graduationValuation: '420000000000', graduationQuote: '88576623265', feeTiersBps: [200, 300, 400], creatorShare: '3/10' });
    });
    // An address that is none is no reason to fall over.
    await withServer(undefined, async (url) => expect((await fetch(`${url}/market/${MINT}`)).status).toBe(503), 'not an address');
  });

  it('shows a market as the service shows it, with amounts as text, and keeps the answer for a moment', async () => {
    const asked: string[] = [];
    await withServer(service(asked), async (url) => {
      const first = await fetch(`${url}/market/${MINT}`);
      expect(first.headers.get('cache-control')).toBe('no-store');
      const shown = (await first.json()) as { shown: boolean; slot: string; phase: string; valuation: string; progress: number };
      expect({ ...shown, progress: undefined }).toEqual({ shown: true, slot: '288', phase: 'curve', valuation: '33700000000', progress: undefined });
      expect(shown.progress > 0 && shown.progress < 0.1).toBe(true);
      await Promise.all([fetch(`${url}/market/${MINT}`), fetch(`${url}/market/${MINT}`)]);
      expect(asked).toEqual([`market ${MINT}`]);
      expect(await (await fetch(`${url}/market/${'cd'.repeat(32)}`)).json()).toEqual({ shown: false, why: 'no_such_market' });
      expect((await fetch(`${url}/market/${MINT.toUpperCase()}`)).status).toBe(400);
      expect((await fetch(`${url}/market/abc`)).status).toBe(400);
    });
  });

  it('gives a quote as an estimate, and refuses what is no question before the service hears of it', async () => {
    const asked: string[] = [];
    await withServer(service(asked), async (url) => {
      expect(await (await fetch(`${url}/quote/${MINT}?side=buy&amount=1000000000`)).json()).toEqual({ quoted: true, estimate: true, out: '28271009510088', fee: '20000000', price: '35371925', change: '0', graduates: false });
      expect(await (await fetch(`${url}/quote/${MINT}?side=buy&amount=1000`)).json()).toEqual({ quoted: false, why: 'too_small' });
      for (const bad of ['side=up&amount=1', 'side=buy', 'side=buy&amount=0', 'side=buy&amount=-1', 'side=buy&amount=1.5', 'side=buy&amount=01', 'side=buy&amount=18446744073709551616', 'side=buy&amount=1&amount=2']) {
        expect((await fetch(`${url}/quote/${MINT}?${bad}`)).status, bad).toBe(400);
      }
      expect(asked).toEqual([`quote ${MINT} buy 1000000000`, `quote ${MINT} buy 1000`]);
    });
  });

  it('takes a shielded address and a claim for a creator, and says nothing of other people', async () => {
    const asked: string[] = [];
    await withServer(service(asked), async (url) => {
      const post = (path: string, body: unknown) => fetch(`${url}${path}`, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) });
      expect(await (await post('/register', { address: '01'.repeat(99) })).json()).toEqual({ registered: true });
      expect((await post('/register', { address: '01'.repeat(98) })).status).toBe(400);
      expect((await post('/register', {})).status).toBe(400);
      expect(await (await post('/claim', { market: MINT, ledger: 'platform' })).json()).toEqual({ claim: 'queued' });
      expect((await post('/claim', { market: 'x' })).status).toBe(400);
      expect(await (await fetch(`${url}/opening/${MINT}`)).json()).toEqual({ ready: false, why: 'the_market_is_open' });
      // A claim through this site is for the creator's ledger, whatever was asked for.
      expect(asked).toEqual(['register 198', `claim ${MINT} creator`, `opening ${MINT}`]);
    });
  });

  it('passes on nothing of what is for whoever runs the service', async () => {
    const asked: string[] = [];
    await withServer(service(asked), async (url) => {
      for (const [method, path] of [['GET', '/status'], ['POST', '/status'], ['POST', '/work'], ['GET', '/work'], ['GET', '/'], ['POST', '/market'], ['POST', '/quote'], ['DELETE', `/market/${MINT}`]] as const) {
        const response = await fetch(`${url}${path}`, { method, ...(method === 'POST' ? { headers: { 'content-type': 'application/json' }, body: '{}' } : {}) });
        expect(response.status, `${method} ${path}`).toBe(404);
      }
      expect(asked).toEqual([]);
    });
  });

  it('says only that the engine did not answer when it did not, or answered as no door does', async () => {
    const down: GhostDoors = { ...service([]), market: async () => { throw new DoorError('/market', 0, '', 'no answer'); }, quote: async () => { throw new DoorError('/quote', 503, 'NOT-NOW', 'full'); } };
    await withServer(down, async (url) => {
      const market = await fetch(`${url}/market/${MINT}`);
      expect(market.status).toBe(502);
      expect(await market.json()).toEqual({ error: { code: 'ENGINE_UNAVAILABLE', message: 'The GHOST engine did not answer.' } });
      expect((await fetch(`${url}/quote/${MINT}?side=sell&amount=5`)).status).toBe(503);
    });
  });

  it('lets one visitor ask only so often', async () => {
    const asked: string[] = [];
    await withServer(service(asked), async (url) => {
      const post = () => fetch(`${url}/claim`, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ market: MINT }) });
      const statuses: number[] = [];
      for (let i = 0; i < 8; i++) statuses.push((await post()).status);
      expect(statuses).toEqual([200, 200, 200, 200, 200, 200, 429, 429]);
      // An opening is counted by itself: a visitor who told the service all she may can still ask for one, so many times.
      const openings: number[] = [];
      for (let i = 0; i < 8; i++) openings.push((await fetch(`${url}/opening/${MINT}`)).status);
      expect(openings).toEqual([200, 200, 200, 200, 200, 200, 429, 429]);
    });
  });
});

describe('what a wallet has to know of the engine, and this site\'s routes as a page asks them', () => {
  const PROGRAM = getAddressDecoder().decode(new Uint8Array(32).fill(84));
  const shielded = async (n: number) => {
    await initializePoseidon();
    return ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(new Uint8Array(32).fill(n) as never)).shieldedAddress();
  };
  const hex = (bytes: Uint8Array): string => Buffer.from(bytes).toString('hex');

  it('says which program and which two addresses the engine is where it was told, and that it is not connected where it was not', async () => {
    const [service198, platform198] = [hex((await shielded(90)).toBytes()), hex((await shielded(91)).toBytes())];
    await withServer(service([]), async (url) => {
      const told = await fetch(`${url}/config`);
      expect(told.headers.get('cache-control')).toBe('no-store');
      expect(await told.json()).toEqual({ program: PROGRAM, service: service198, platform: platform198 });
    }, undefined, { program: PROGRAM, service: service198, platform: platform198 });
    // Told nothing, told half, told what is no address: a page can show a market and send nothing.
    for (const engine of [undefined, { program: PROGRAM, service: service198 }, { program: 'not a program', service: service198, platform: platform198 }, { program: PROGRAM, service: service198.slice(2), platform: platform198 }, { program: PROGRAM, service: service198.toUpperCase(), platform: platform198 }]) {
      await withServer(service([]), async (url) => {
        const told = await fetch(`${url}/config`);
        expect(told.status).toBe(503);
        expect(((await told.json()) as { error: { code: string } }).error.code).toBe('ENGINE_NOT_CONNECTED');
        expect((await fetch(`${url}/market/${MINT}`)).status).toBe(200);
      }, undefined, engine);
    }
    // And nothing without the service, whatever it was told.
    await withServer(undefined, async (url) => expect((await fetch(`${url}/config`)).status).toBe(503), undefined, { program: PROGRAM, service: service198, platform: platform198 });
  });

  it('takes what the environment says where nothing else was said', async () => {
    const [service198, platform198] = [hex((await shielded(90)).toBytes()), hex((await shielded(91)).toBytes())];
    const names = ['GHOST_ENGINE_PROGRAM', 'GHOST_ENGINE_SERVICE_ADDRESS', 'GHOST_ENGINE_PLATFORM_ADDRESS'] as const;
    const before = names.map((name) => process.env[name]);
    try {
      [PROGRAM, service198, platform198].forEach((value, i) => (process.env[names[i] ?? ''] = value));
      await withServer(service([]), async (url) => expect(await (await fetch(`${url}/config`)).json()).toEqual({ program: PROGRAM, service: service198, platform: platform198 }));
    } finally {
      names.forEach((name, i) => (before[i] === undefined ? delete process.env[name] : (process.env[name] = before[i])));
    }
  });

  it('is asked by a page through one client, which reads every answer and takes none on trust', async () => {
    const [serviceAddress, platformAddress] = [await shielded(90), await shielded(91)];
    const asked: string[] = [];
    const mint = getAddressDecoder().decode(Uint8Array.from(Buffer.from(MINT, 'hex')));
    await withServer(service(asked), async (url) => {
      const site = engineSite({ baseUrl: `${url}/` });
      const config = await site.config();
      expect([config.program, hex(config.service.toBytes()), hex(config.platform.toBytes())]).toEqual([PROGRAM, hex(serviceAddress.toBytes()), hex(platformAddress.toBytes())]);
      expect(await site.market(mint)).toEqual({ shown: true, slot: 288n, phase: 'curve', valuation: 33_700_000_000n, progress: expect.any(Number) });
      expect(await site.market(getAddressDecoder().decode(new Uint8Array(32).fill(0xcd)))).toEqual({ shown: false, why: 'no_such_market' });
      expect(await site.quote(mint, 'buy', 1_000_000_000n)).toEqual({ quoted: true, out: 28_271_009_510_088n, fee: 20_000_000n, price: 35_371_925n, change: 0n, graduates: false });
      expect(await site.quote(mint, 'buy', 1_000n)).toEqual({ quoted: false, why: 'too_small' });
      expect(await site.opening(mint)).toEqual({ ready: false, why: 'the_market_is_open' });
      expect(await site.register(serviceAddress)).toBe(true);
      expect(await site.askForFees(mint)).toBe('queued');
      expect(asked).toEqual([`market ${MINT}`, `market ${'cd'.repeat(32)}`, `quote ${MINT} buy 1000000000`, `quote ${MINT} buy 1000`, `opening ${MINT}`, 'register 198', `claim ${MINT} creator`]);
      await expect(site.market('not an address')).rejects.toThrow();
    }, undefined, { program: PROGRAM, service: hex(serviceAddress.toBytes()), platform: hex(platformAddress.toBytes()) });
  });

  it('tells a page that the engine is not there, and refuses an opening that is no instruction', async () => {
    const mint = getAddressDecoder().decode(Uint8Array.from(Buffer.from(MINT, 'hex')));
    await withServer(undefined, async (url) => {
      const site = engineSite({ baseUrl: url });
      await expect(site.config()).rejects.toMatchObject({ code: 'ENGINE_NOT_CONNECTED' });
      await expect(site.market(mint)).rejects.toBeInstanceOf(EngineUnavailable);
    });
    const good = { program: 'ab'.repeat(32), data: '18', accounts: [{ key: 'cd'.repeat(32), signer: true, writable: true }] };
    const handing = (instructions: unknown): GhostDoors => ({ ...service([]), opening: async () => ({ ready: true, instructions } as never) });
    await withServer(handing([good]), async (url) => expect(await engineSite({ baseUrl: url }).opening(mint)).toEqual({ ready: true, instructions: [good] }));
    for (const bad of [[], [{ ...good, program: 'xyz' }], [{ ...good, data: '1' }], [{ ...good, accounts: [{ key: 'cd'.repeat(32), signer: 'yes', writable: true }] }], [{ program: good.program, data: good.data }], 'an opening']) {
      await withServer(handing(bad), async (url) => {
        await expect(engineSite({ baseUrl: url }).opening(mint), JSON.stringify(bad)).rejects.toMatchObject({ code: 'BAD_OPENING' });
      });
    }
    // A site that is not there at all.
    await expect(engineSite({ baseUrl: 'http://127.0.0.1:1/api/ghost-engine' }).market(mint)).rejects.toMatchObject({ code: 'NO_ANSWER' });
  });
});

describe('what a wallet asks the ledger to read its notes, through this site\'s relay', () => {
  const MARKET = '4vJ9JU1bJJE96FWSJKvHsmmFADCg4gpZQff4P3bkLKi';
  const SIGNATURE = '5'.repeat(88);

  it('is passed on: a page of a market\'s history, older than a transaction or not, and a transaction as the node has it', () => {
    expect(checkCall({ method: 'getSignaturesForAddress', params: [MARKET, { limit: HISTORY_PAGE, commitment: 'confirmed' }] })).toBeNull();
    expect(checkCall({ method: 'getSignaturesForAddress', params: [MARKET, { limit: HISTORY_PAGE, commitment: 'confirmed', before: SIGNATURE }] })).toBeNull();
    expect(checkCall({ method: 'getTransaction', params: [SIGNATURE, { encoding: 'json', commitment: 'confirmed', maxSupportedTransactionVersion: 1 }] })).toBeNull();
    expect(checkCall({ method: 'getAccountInfo', params: [MARKET, { encoding: 'base64', commitment: 'confirmed' }] })).toBeNull();
  });

  it('is asked a page at a time, and a page is as long as the relay serves and no longer', () => {
    // The relay hands out so many entries of an address's history in one answer. The flows ask for exactly that.
    expect(checkCall({ method: 'getSignaturesForAddress', params: [MARKET, { limit: HISTORY_PAGE + 1, commitment: 'confirmed' }] })).not.toBeNull();
    expect(HISTORY_PAGE).toBe(10);
  });
});
V62B_FILE_16
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-web.test.ts" <<'V62B_FILE_17'
/** What the engine's page does with numbers and addresses: whole numbers in, text out, nothing through a float. */
import { describe, expect, it } from 'vitest';
import { ShieldedKeypair, SigningKey, initializePoseidon } from '@heliuslabs/spr/keypair';
import { type Address, getAddressDecoder } from '@solana/kit';
import { type EngineLedger, FlowError } from '../shared/src/ghost-engine/flows.js';
import { type OrderTerms, marketAddress, orderHash, publicOrderNote } from '../shared/src/ghost-engine/order.js';
import { EngineUnavailable } from '../shared/src/ghost-engine/site.js';
import {
  type KeptOrder, PAID_PAGES, PAID_TRANSACTIONS, fateWords, goodForWords, keepOrder, keptOrders, keptTerms, lamportsPerToken, limitOfOneToken, mintHex, noteWords, paidWords, phaseWords, priceOfOneToken, readWords, remembering, typed, units,
  whyNot,
} from '../web/src/ghost-engine.js';

describe('the engine page', () => {
  it('writes an amount with its decimals and no rounding', () => {
    expect(units(33_700_000_000n, 9)).toBe('33.7');
    expect(units(419_000_000_000n, 9, 4)).toBe('419');
    expect(units(28_271_009_510_088n, 6)).toBe('28,271,009.510088');
    expect(units(1n, 9)).toBe('0.000000001');
    expect(units(1_234_567_890_123_456_789n, 9, 2)).toBe('1,234,567,890.12');
    expect(units(0n, 9)).toBe('0');
  });

  it('reads an amount somebody typed, or refuses it', () => {
    expect(typed('1', 9)).toBe(1_000_000_000n);
    expect(typed(' 0.5 ', 9)).toBe(500_000_000n);
    expect(typed('1,000.25', 6)).toBe(1_000_250_000n);
    expect(typed('0.000000001', 9)).toBe(1n);
    for (const no of ['', '0', '0.0', '-1', '1e9', '0.0000000001', 'abc', '1.2.3', '.5']) expect(typed(no, 9), no).toBeNull();
  });

  it('turns a token address into the 32 bytes the engine names a market by', () => {
    expect(mintHex('So11111111111111111111111111111111111111112')).toBe('069b8857feab8184fb687f634618c035dac439dc1aeb3b5598a0f00000000001');
    expect(mintHex(' 11111111111111111111111111111111 ')).toBe('00'.repeat(32));
    expect(() => mintHex('not an address')).toThrow();
  });

  it('says what a token costs and where a market stands', () => {
    expect(lamportsPerToken(30_000_000_000n)).toBe(30n);
    expect(lamportsPerToken(420_000_000_000n)).toBe(420n);
    expect(phaseWords('curve')).toBe('On its curve, up to 420 SOL');
    expect(phaseWords('pool')).toContain('pool');
  });

  it('says what one token costs, and what an order pays for one at most, in SOL and without rounding up', () => {
    expect(priceOfOneToken(30_000_000_000n)).toBe('0.00000003');
    expect(priceOfOneToken(31_800_000_000n)).toBe('0.0000000318');
    expect(priceOfOneToken(420_000_000_000n)).toBe('0.00000042');
    expect(priceOfOneToken(33_333_333_333n)).toBe('0.000000033333');
    // A limit is lamports for a base unit, times a million million: 32,786,000 of them are 32.786 lamports a token.
    expect(limitOfOneToken(32_786_000n)).toBe('0.000000032786');
    expect(limitOfOneToken(1_000_000_000_000_000n)).toBe('1');
  });

  it('says for how long an order may be filled', () => {
    expect([150n, 750n, 9_000n, 18_000n].map(goodForWords)).toEqual(['about a minute', 'about 5 minutes', 'about an hour', 'about 2 hours']);
  });

  it('says why something did not get through, in a sentence, and passes on what the ledger said', () => {
    expect(whyNot(new FlowError('FAILED', 'market', 'The transaction failed on the ledger.', '{"InstructionError":[1,{"Custom":7010}]}'))).toBe('The transaction failed on the ledger. ({"InstructionError":[1,{"Custom":7010}]})');
    expect(whyNot(new FlowError('BAD_FORM', 'token', 'A symbol is 1 to 10 capital letters and digits.', 'x'))).toBe('A symbol is 1 to 10 capital letters and digits.');
    expect(whyNot(new EngineUnavailable('ENGINE_NOT_CONNECTED', 'x'))).toBe('The GHOST engine is not connected to this site.');
    expect(whyNot(new EngineUnavailable('RATE_LIMIT', 'x'))).toBe('Asked too often. Wait a minute.');
    expect(whyNot(new EngineUnavailable('NO_ANSWER', 'x'))).toBe('The GHOST engine did not answer.');
    expect(whyNot(new Error('Unlock or create a wallet first.'))).toBe('Unlock or create a wallet first.');
    expect(whyNot(undefined)).toBe('That did not work.');
  });

  it('keeps the orders a wallet made in a browser, each wallet\'s by itself, and reads nothing it did not write', () => {
    const kept = new Map<string, string>();
    const keeps = { getItem: (key: string) => kept.get(key) ?? null, setItem: (key: string, value: string) => void kept.set(key, value) };
    const order = (n: number): KeptOrder => ({ mint: 'So11111111111111111111111111111111111111112', signature: `sig${n}`, orderHash: 'ab'.repeat(32), lamports: '1000000000', limit: '32786000', lastSlot: '888', nonce: String(n), blinding: '00'.repeat(32), madeAt: n });
    expect(keptOrders(keeps, 'alice')).toEqual([]);
    keepOrder(keeps, 'alice', order(1));
    keepOrder(keeps, 'alice', order(2));
    keepOrder(keeps, 'alice', order(2));
    keepOrder(keeps, 'bob', order(3));
    expect(keptOrders(keeps, 'alice').map((o) => o.signature)).toEqual(['sig2', 'sig1']);
    expect(keptOrders(keeps, 'bob').map((o) => o.signature)).toEqual(['sig3']);
    // What is there and is not an order of this page is left out, not shown.
    kept.set('ghost-engine:orders:carol', JSON.stringify([order(4), { ...order(5), limit: '<script>' }, 'x', null, { signature: 'sig6' }]));
    expect(keptOrders(keeps, 'carol').map((o) => o.signature)).toEqual(['sig4']);
    kept.set('ghost-engine:orders:dave', 'not json');
    expect(keptOrders(keeps, 'dave')).toEqual([]);
    for (let n = 10; n < 230; n++) keepOrder(keeps, 'erin', order(n));
    expect(keptOrders(keeps, 'erin').length).toBe(200);
  });

  it('makes the terms and the note of an order again from what the browser kept, and says in words what became of it', async () => {
    await initializePoseidon();
    const hex = (bytes: Uint8Array): string => Buffer.from(bytes).toString('hex');
    const decode = getAddressDecoder();
    const [program, mint] = [decode.decode(new Uint8Array(32).fill(84)), decode.decode(new Uint8Array(32).fill(71))];
    const addressOf = (seed: number) => ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(new Uint8Array(32).fill(seed) as never)).shieldedAddress();
    const [pay, service] = [addressOf(31), addressOf(9)];
    const market = await marketAddress(program, mint, service.viewingPublicKey.toBytes());
    const terms: OrderTerms = { side: 'buy', limit: 33_770n, lastSlot: 5_750n, nonce: 1_932_287_472_935_555_589n, pay };
    const blinding = Uint8Array.of(0, ...new Uint8Array(31).fill(9));
    const kept: KeptOrder = { mint, signature: 'sig1', orderHash: hex(orderHash(terms)), lamports: '2000000000', limit: '33770', lastSlot: '5750', nonce: '1932287472935555589', blinding: hex(blinding), madeAt: 1 };
    const again = keptTerms(kept, program, market, pay);
    // The terms the order was made with, and the note the pool appended for it: what its maker's flow handed back.
    expect([again?.terms.side, again?.terms.limit, again?.terms.lastSlot, again?.terms.nonce, hex(again?.terms.pay.toBytes() ?? new Uint8Array())]).toEqual(['buy', 33_770n, 5_750n, 1_932_287_472_935_555_589n, hex(pay.toBytes())]);
    expect(hex(again?.note ?? new Uint8Array())).toBe(hex(publicOrderNote(program, { market, terms, lamports: 2_000_000_000n, blinding })));
    // Another wallet's address, or anything of the order that is not as it was kept, and it is no order of this
    // wallet: the terms do not make the hash that was kept. What is not a number or not hex is none either.
    expect(keptTerms(kept, program, market, addressOf(32))).toBeNull();
    for (const bent of [{ limit: '33771' }, { lastSlot: '5751' }, { nonce: '1' }, { orderHash: 'ab'.repeat(32) }, { limit: '0x10' }, { nonce: '' }, { lamports: 'many' }, { blinding: 'zz' }, { blinding: '01'.repeat(32) }, { lamports: '0' }]) expect(keptTerms({ ...kept, ...bent }, program, market, pay), JSON.stringify(bent)).toBeNull();
    // Another amount is another note, and its terms are still the order's: no payment would be found for it.
    expect(hex(keptTerms({ ...kept, lamports: '2000000001' }, program, market, pay)?.note ?? new Uint8Array())).not.toBe(hex(again?.note ?? new Uint8Array()));
    // What became of it, in words.
    const paidAt = { signature: 'x', slot: 812n, leaves: [14n] };
    expect(fateWords({ state: 'filled', ...paidAt }, false)).toBe('filled in slot 812');
    expect(fateWords({ state: 'paid_back', ...paidAt }, false)).toBe('not filled, and paid back in slot 812');
    expect(fateWords({ state: 'waiting' }, false)).toBe('waiting: it can still be filled');
    expect(fateWords({ state: 'lapsed' }, false)).toBe('not filled, and its last slot has passed: it is paid back when the service next has nothing else to do');
    // Where older transactions were not read, an order that was not found is not said to be waiting.
    for (const state of ['waiting', 'lapsed'] as const) expect(fateWords({ state }, true)).toBe('not paid in what was read of this market; older transactions, if there are any, were not read');
    // What was found was found, however much was read.
    expect(fateWords({ state: 'filled', ...paidAt }, true)).toBe('filled in slot 812');
    expect(fateWords(null, false)).toBe('what became of it cannot be told from what this browser kept');
  });

  it('asks the ledger for a page of a history and for a transaction once in one look, and again for what it could not have', async () => {
    const asked: string[] = [];
    let fails = 1;
    const ledger = {
      slot: async () => 9n,
      async history(address: Address, limit: number, before?: string) {
        asked.push(`history ${address} ${limit} ${before ?? '-'}`);
        return [{ signature: 's1', slot: 5n, failed: false }];
      },
      async transaction(signature: string) {
        asked.push(`transaction ${signature}`);
        if (signature === 'lost' && fails-- > 0) throw new Error('the node is away');
        return { signature, slot: 5n, failed: false, groups: [] };
      },
    } as unknown as EngineLedger;
    const one = remembering(ledger);
    const market = 'So11111111111111111111111111111111111111112' as Address;
    expect([await one.history(market, 10), await one.history(market, 10), await one.history(market, 10, 's1')].map((page) => page.length)).toEqual([1, 1, 1]);
    expect([(await one.transaction('s1'))?.signature, (await one.transaction('s1'))?.signature, await one.slot()]).toEqual(['s1', 's1', 9n]);
    expect(asked).toEqual([`history ${market} 10 -`, `history ${market} 10 s1`, 'transaction s1']);
    // What failed is not remembered: it is asked for again.
    await expect(one.transaction('lost')).rejects.toThrow('the node is away');
    expect((await one.transaction('lost'))?.signature).toBe('lost');
    expect(asked.filter((line) => line === 'transaction lost').length).toBe(2);
    // Another look is another reading.
    await remembering(ledger).history(market, 10);
    expect(asked.filter((line) => line === `history ${market} 10 -`).length).toBe(2);
  });

  it('says what a market paid a wallet: each note in its own unit, and how much of the market\'s history was read', () => {
    const mint = 'WNUeVPqzUj2gVcHfZFXQJpGGXypjrbQnwaxRXiCcteF';
    const sol = '11111111111111111111111111111111';
    const note = (asset: string, amount: bigint, spent = false, paidBack = false) => ({ asset: asset as never, amount, slot: 78n, spent, paidBack });
    // A note of the market's token is in tokens of six decimals; any other note a market pays is lamports.
    expect(noteWords(note(mint, 60_409_924_487_594n), mint)).toBe('60,409,924.487594 tokens, paid in slot 78');
    expect(noteWords(note(sol, 23_400_000n), mint)).toBe('0.0234 SOL, paid in slot 78');
    expect(noteWords(note(mint, 1n, true), mint)).toBe('0.000001 tokens, paid in slot 78, spent since');
    // An order paid back is said to be one: it is what the order held, come back, and no payment.
    expect(noteWords(note(sol, 1_000_000_000n, false, true), mint)).toBe('1 SOL, paid back in slot 78: an order of yours that was not filled');
    expect(noteWords(note(mint, 2_500_000n, true, true), mint)).toBe('2.5 tokens, paid back in slot 78: an order of yours that was not filled, spent since');
    expect(readWords({ transactions: 1, tried: 1, more: false })).toBe('One transaction of this market, one output tried');
    expect(readWords({ transactions: 5, tried: 13, more: false })).toBe('5 transactions of this market, 13 outputs tried');
    expect(readWords({ transactions: 50, tried: 150, more: true })).toBe('50 transactions of this market, 150 outputs tried. Older transactions of this market, if there are any, were not read');
    const held = (spent: readonly boolean[], more = false) => ({ notes: spent.map((s) => ({ spent: s })) as never, more });
    expect(paidWords(held([]))).toBe('This market has paid this wallet nothing.');
    expect(paidWords(held([], true))).toBe('None of what was read is yours. Older transactions of this market, if there are any, were not read.');
    expect(paidWords(held([false]))).toBe('One note of yours. It is unspent, as far as the transactions that were read go.');
    expect(paidWords(held([false, false]))).toBe('2 notes of yours. All of them are unspent, as far as the transactions that were read go.');
    expect(paidWords(held([false, true, true]))).toBe('3 notes of yours. 1 of them is unspent, as far as the transactions that were read go.');
    expect(paidWords(held([false, false, true]))).toBe('3 notes of yours. 2 of them are unspent, as far as the transactions that were read go.');
    expect(paidWords(held([true]))).toBe('One note of yours. It was spent, as far as the transactions that were read go.');
    expect(paidWords(held([true, true]))).toBe('2 notes of yours. All of them were spent, as far as the transactions that were read go.');
    // What one look reads at most: so many pages of the relay's ten.
    expect([PAID_PAGES, PAID_TRANSACTIONS]).toEqual([5, 50]);
    expect(whyNot(new FlowError('NO_KEYS', 'notes', 'This wallet cannot read notes: it holds no keys of the pool.'))).toBe('This wallet cannot read notes: it holds no keys of the pool.');
  });
});
V62B_FILE_17
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-instructions.test.ts" <<'V62B_FILE_18'
/**
 * The instructions a wallet sends to the GHOST program, whole, held against a
 * run of the engine: for every public order, every creation of a market and
 * every opening the run sent, the instruction built here names the same
 * program and the same accounts in the same order, each with what may be done
 * to it, and carries the same data.
 *
 * The run's transactions are read with this repository's own reader of
 * version 1 messages. That it reads what the engine's Rust code wrote is the
 * first thing this file shows.
 */
import { AccountRole, type Address, type Blockhash, type Instruction, createKeyPairSignerFromPrivateKeyBytes, getAddressDecoder, mergeRoles } from '@solana/kit';
import { decodeRingDepositInstructionData } from '@heliuslabs/spr/internal';
import { ShieldedKeypair, SigningKey, X25519PublicKey, initializePoseidon } from '@heliuslabs/spr/keypair';
import { beforeAll, describe, expect, it } from 'vitest';
import { readOpening } from '../shared/src/ghost-engine/doors.js';
import { drawBlinding, drawCreationNote, drawElement, drawNonce, drawSalt, drawViewTag } from '../shared/src/ghost-engine/draw.js';
import {
  COMPUTE_UNITS, SYSTEM_PROGRAM, TOKEN_PROGRAM,
  createMarketInstruction, creationDepositInstruction, doorInstruction, ghostTransaction, marketCreationInstructions, publicOrderInstruction,
} from '../shared/src/ghost-engine/instructions.js';
import { type MarketAddress, type OrderTerms, SOL_ASSET, depositNoteHash, marketAddress, ringElement } from '../shared/src/ghost-engine/order.js';
import { type FeeTierBps, SUPPLY } from '../shared/src/ghost-engine/profile.js';
import { decompileMessage } from '../shared/src/tx.js';
import { NO_RUN, RUN, exchanges, fixtureBytes, hex, markets, roles, script, serviceSeed, transaction, transactions, unhex, walletSeeds } from './ghost-engine-run.js';

const decode = getAddressDecoder();
/** The GHOST program of the engine's test runs: 32 bytes that are no key of anybody's. */
const PROGRAM = decode.decode(new Uint8Array(32).fill(84));
const keypair = (seed: Uint8Array): ShieldedKeypair => ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(seed as never));
const walletOf = async (seed: Uint8Array): Promise<Address> => (await createKeyPairSignerFromPrivateKeyBytes(seed)).address;
const signs = (role: AccountRole): boolean => role === AccountRole.WRITABLE_SIGNER || role === AccountRole.READONLY_SIGNER;

/** An instruction as one line: the program, every account with what may be done to it, the data. */
const line = (i: Instruction | undefined): string =>
  i === undefined ? 'no instruction' : `${i.programAddress} ${(i.accounts ?? []).map((a) => `${a.address}:${a.role}`).join(',')} ${hex(new Uint8Array(i.data ?? []))}`;

/**
 * An instruction as a transaction can carry it. A message says once for each address what may be done to it. An
 * instruction that names an address twice, once to be written to and once only to be read, reads back with the
 * more that was asked for in both places.
 */
const asCarried = (i: Instruction): Instruction => {
  const most = new Map<string, AccountRole>();
  for (const a of i.accounts ?? []) most.set(a.address, mergeRoles(most.get(a.address) ?? AccountRole.READONLY, a.role));
  return { ...i, accounts: (i.accounts ?? []).map((a) => ({ address: a.address, role: most.get(a.address) ?? a.role })) };
};

const envelope = (payer: Address, computeUnits: number) => ({ payer, lifetime: { blockhash: decode.decode(new Uint8Array(32).fill(9)) as string as Blockhash, lastValidBlockHeight: 1_000n }, computeUnits });

beforeAll(async () => {
  await initializePoseidon();
});

describe('an instruction of the engine and its transaction', () => {
  const creator = decode.decode(new Uint8Array(32).fill(7));
  const other = decode.decode(new Uint8Array(32).fill(8));
  const instruction: Instruction = {
    programAddress: PROGRAM,
    accounts: [
      { address: other, role: AccountRole.WRITABLE },
      { address: creator, role: AccountRole.WRITABLE_SIGNER },
      { address: TOKEN_PROGRAM, role: AccountRole.READONLY },
      { address: SYSTEM_PROGRAM, role: AccountRole.READONLY },
    ],
    data: Uint8Array.of(4, 1, 2, 3),
  };

  it('travels in a transaction of version 1 that reads back as it was made', () => {
    const tx = ghostTransaction(instruction, envelope(creator, COMPUTE_UNITS.createMarket));
    const back = decompileMessage(new Uint8Array(tx.messageBytes));
    expect(back.version).toBe(1);
    expect(back.feePayer).toBe(creator);
    expect(back.instructions.length).toBe(1);
    expect(line(back.instructions[0])).toBe(line(instruction));
    // The units it asks for and what it offers for them stand in the message: no instruction for the compute budget.
    expect(back.computeUnitLimit).toBe(60_000);
    expect(back.priorityFeeLamports).toBe(60n);
    expect(decompileMessage(new Uint8Array(ghostTransaction(instruction, { ...envelope(creator, COMPUTE_UNITS.opening), microLamportsPerUnit: 2_500 }).messageBytes)).priorityFeeLamports).toBe(1_250n);
    // One signature place, and nobody has signed yet.
    expect(Object.keys(tx.signatures)).toEqual([creator]);
    expect(tx.signatures[creator]).toBeNull();
  });

  it('is refused where another wallet than the one that pays would have to sign', () => {
    expect(() => ghostTransaction(instruction, envelope(other, COMPUTE_UNITS.createMarket))).toThrow(RangeError);
    const two: Instruction = { ...instruction, accounts: [...(instruction.accounts ?? []), { address: other, role: AccountRole.READONLY_SIGNER }] };
    expect(() => ghostTransaction(two, envelope(creator, COMPUTE_UNITS.createMarket))).toThrow(RangeError);
  });

  it('is taken from the service only if nobody but the creator has to sign it', () => {
    const key = (fill: number): string => hex(new Uint8Array(32).fill(fill));
    const handed = { program: key(84), data: '18ff', accounts: [{ key: key(8), signer: false, writable: true }, { key: key(7), signer: true, writable: true }, { key: key(0), signer: false, writable: false }] };
    const taken = doorInstruction(handed, creator);
    expect(line(taken)).toBe(`${PROGRAM} ${other}:${AccountRole.WRITABLE},${creator}:${AccountRole.WRITABLE_SIGNER},${SYSTEM_PROGRAM}:${AccountRole.READONLY} 18ff`);
    expect(() => doorInstruction(handed, other)).toThrow(RangeError);
    expect(() => doorInstruction({ ...handed, accounts: [...handed.accounts, { key: key(8), signer: true, writable: false }] }, creator)).toThrow(RangeError);
    expect(() => doorInstruction({ ...handed, data: 'zz' }, creator)).toThrow(RangeError);
  });
});

describe('what a wallet draws', () => {
  it('is of the length it is used at, begins with a zero byte where it is a number of the pool, and is never the same twice', () => {
    for (const draw of [drawElement, drawBlinding, drawViewTag]) {
      const [a, b] = [draw(), draw()];
      expect([a.length, a[0], b.length, b[0]]).toEqual([32, 0, 32, 0]);
      expect(hex(a)).not.toBe(hex(b));
      expect(a.subarray(1).some((x) => x !== 0)).toBe(true);
    }
    expect([drawSalt().length, hex(drawSalt()) === hex(drawSalt())]).toEqual([16, false]);
    const nonces = new Set([drawNonce(), drawNonce(), drawNonce(), drawNonce()]);
    expect(nonces.size).toBe(4);
    for (const n of nonces) expect(n >= 0n && n < 1n << 64n).toBe(true);
    const note = drawCreationNote();
    expect([note.blinding.length, note.blinding[0], note.context.length, note.context[0], note.salt.length, note.viewTag.length]).toEqual([32, 0, 32, 0, 16, 32]);
    expect(hex(note.blinding)).not.toBe(hex(note.context));
  });
});

describe.skipIf(!RUN)('instructions and transactions against a run of the engine', () => {
  const service = (): ShieldedKeypair => keypair(serviceSeed());
  const marketOf = async (label: string): Promise<MarketAddress> => marketAddress(PROGRAM, decode.decode(markets()[label]?.mint ?? new Uint8Array(32)), service().viewingPublicKey().toBytes());

  it('reads every transaction the run signed: version 1, one instruction, one signer who pays', () => {
    const all = transactions();
    const units = new Map<number, number>();
    for (const t of all) {
      const m = decompileMessage(t.message);
      expect(m.version, t.file).toBe(1);
      expect(m.instructions.length, t.file).toBe(1);
      const signers = (m.instructions[0]?.accounts ?? []).filter((a) => signs(a.role)).map((a) => a.address);
      expect(signers.every((s) => s === m.feePayer), t.file).toBe(true);
      // What the engine offers for a compute unit: a thousandth of a lamport, for the whole of what it asks for.
      expect(m.priorityFeeLamports, t.file).toBe(BigInt(Math.ceil((m.computeUnitLimit ?? 0) / 1_000)));
      units.set(m.computeUnitLimit ?? 0, (units.get(m.computeUnitLimit ?? 0) ?? 0) + 1);
    }
    expect(all.length).toBeGreaterThanOrEqual(75);
    expect([...units.keys()].sort((a, b) => a - b)).toEqual([60_000, 200_000, 280_000, 350_000, 500_000]);
  });

  it('builds the instruction of every public order of the run, with its accounts', async () => {
    const seeds = walletSeeds();
    const key = service();
    let built = 0;
    for (const l of script().filter((x) => x.kind === 'public')) {
      const sent = decompileMessage(transaction(l.name).message);
      const recorded = sent.instructions[0];
      const seed = seeds[l.detail['maker'] ?? ''] ?? new Uint8Array(32);
      const wallet = await walletOf(seed);
      const maker = keypair(seed);
      expect(sent.feePayer, l.name).toBe(wallet);
      const entry = decodeRingDepositInstructionData(new Uint8Array(recorded?.data ?? []).subarray(2)).deposits[0];
      expect(entry).toBeDefined();
      if (!entry) continue;
      // What its maker drew when she made it: the blinding is in the body the service reads, the salt and the tag in the entry.
      const body = key.decryptRingDeposit(entry.encrypted.ciphertext, X25519PublicKey.fromBytes(entry.encrypted.txViewingPublicKey), entry.encrypted.salt);
      const terms: OrderTerms = { side: 'buy', limit: BigInt(l.detail['limit'] ?? '0'), lastSlot: BigInt(l.detail['expiry'] ?? '0'), nonce: BigInt(l.detail['nonce'] ?? '0'), pay: maker.shieldedAddress() };
      const order = await publicOrderInstruction(PROGRAM, wallet, maker, { market: await marketOf(l.detail['market'] ?? ''), terms, lamports: BigInt(l.detail['amount'] ?? '0'), blinding: body.subarray(0, 32), salt: entry.encrypted.salt, viewTag: entry.viewTag });
      expect(line(order.instruction), l.name).toBe(line(recorded));
      expect(hex(order.built.orderHash), l.name).toBe(hex(entry.ringDataHash));
      expect([sent.computeUnitLimit, sent.priorityFeeLamports], l.name).toEqual([COMPUTE_UNITS.deposit, 200n]);
      // The transaction this repository makes of it carries that instruction, and asks and offers what the run's did.
      const again = decompileMessage(new Uint8Array(ghostTransaction(order.instruction, envelope(wallet, COMPUTE_UNITS.deposit)).messageBytes));
      expect([line(again.instructions[0]), again.feePayer, again.computeUnitLimit, again.priorityFeeLamports], l.name).toEqual([line(recorded), wallet, sent.computeUnitLimit, sent.priorityFeeLamports]);
      built += 1;
    }
    expect(built).toBeGreaterThanOrEqual(10);
  });

  it('builds the two instructions that create each market of the run, with their accounts', async () => {
    const public_ = roles();
    const seed = walletSeeds()['creator'] ?? new Uint8Array(32);
    const wallet = await walletOf(seed);
    const creator = keypair(seed);
    const key = service();
    const ring = ringElement(PROGRAM);
    let created = 0;
    for (const [index, [label, m]] of Object.entries(markets()).entries()) {
      const market = await marketOf(label);
      // The deposit of the two notes: the whole supply and one lamport, each with what the run drew for it.
      const supplied = decompileMessage(transaction(`supply_${label}`).message);
      const recorded = decodeRingDepositInstructionData(new Uint8Array(supplied.instructions[0]?.data ?? []).subarray(2));
      const blindings = recorded.deposits.map((d) => key.decryptRingDeposit(d.encrypted.ciphertext, X25519PublicKey.fromBytes(d.encrypted.txViewingPublicKey), d.encrypted.salt));
      const n = BigInt(2 * index);
      const note = (i: 0 | 1) => ({ blinding: blindings[i] ?? new Uint8Array(0), context: fixtureBytes('creation-context', n + BigInt(i)), salt: fixtureBytes('creation-salt', n + BigInt(i)).subarray(16), viewTag: fixtureBytes('creation-tag', n + BigInt(i)) });
      const deposit = await creationDepositInstruction(PROGRAM, wallet, creator, market, [note(0), note(1)]);
      expect(line(deposit), label).toBe(line(supplied.instructions[0]));
      expect([supplied.feePayer, supplied.computeUnitLimit, supplied.priorityFeeLamports], label).toEqual([wallet, COMPUTE_UNITS.deposit, 200n]);
      // The creation itself names the hash of the market's first state and those two notes.
      const notes = [depositNoteHash(ring, m.mint, SUPPLY, new Uint8Array(32), recorded.deposits[0]?.ownerUtxoHash ?? new Uint8Array(0)), depositNoteHash(ring, SOL_ASSET, 1n, new Uint8Array(32), recorded.deposits[1]?.ownerUtxoHash ?? new Uint8Array(0))] as const;
      const create = createMarketInstruction(PROGRAM, wallet, { config: { market, ring, bps: m.bps, creatorOwnerHash: unhex(public_['creator']?.ownerHash ?? ''), platformOwnerHash: unhex(public_['platform']?.ownerHash ?? '') }, notes, name: m.name, symbol: m.symbol, link: m.link });
      const sent = decompileMessage(transaction(`create_${label}`).message);
      expect(line(create), label).toBe(line(sent.instructions[0]));
      expect([sent.feePayer, sent.computeUnitLimit, sent.priorityFeeLamports], label).toEqual([wallet, COMPUTE_UNITS.createMarket, 60n]);
      created += 1;
    }
    expect(created).toBe(3);
  });

  it('makes both instructions of a creation from what a creator decides and draws, and they are the run\'s', async () => {
    const seed = walletSeeds()['creator'] ?? new Uint8Array(32);
    const wallet = await walletOf(seed);
    const key = service();
    let created = 0;
    for (const [index, [label, m]] of Object.entries(markets()).entries()) {
      // What the run's creator drew: the blindings are in the bodies the service reads, the rest the run derives.
      const supplied = decompileMessage(transaction(`supply_${label}`).message);
      const recorded = decodeRingDepositInstructionData(new Uint8Array(supplied.instructions[0]?.data ?? []).subarray(2));
      const blindings = recorded.deposits.map((d) => key.decryptRingDeposit(d.encrypted.ciphertext, X25519PublicKey.fromBytes(d.encrypted.txViewingPublicKey), d.encrypted.salt));
      const n = BigInt(2 * index);
      const note = (i: 0 | 1) => ({ blinding: blindings[i] ?? new Uint8Array(0), context: fixtureBytes('creation-context', n + BigInt(i)), salt: fixtureBytes('creation-salt', n + BigInt(i)).subarray(16), viewTag: fixtureBytes('creation-tag', n + BigInt(i)) });
      // Nothing is taken from the run's creation here: the two notes it names are computed from the blindings.
      const made = await marketCreationInstructions(PROGRAM, wallet, keypair(seed), {
        mint: decode.decode(m.mint),
        bps: m.bps as FeeTierBps,
        name: m.name,
        symbol: m.symbol,
        link: m.link,
        serviceViewingKey: key.viewingPublicKey().toBytes(),
        platformOwnerHash: unhex(roles()['platform']?.ownerHash ?? ''),
        notes: [note(0), note(1)],
      });
      expect(line(made.create), label).toBe(line(decompileMessage(transaction(`create_${label}`).message).instructions[0]));
      expect(line(made.deposit), label).toBe(line(supplied.instructions[0]));
      expect(made.market.account, label).toBe((await marketOf(label)).account);
      created += 1;
    }
    expect(created).toBe(3);
  });

  it('takes every opening the service handed out at its door, and it is the instruction the creator sent', async () => {
    const seeds = walletSeeds();
    const creator = await walletOf(seeds['creator'] ?? new Uint8Array(32));
    const stranger = await walletOf(seeds['stranger'] ?? new Uint8Array(32).fill(1));
    const sent = transactions().map((t) => ({ file: t.file, message: decompileMessage(t.message) }));
    let openings = 0;
    for (const e of exchanges().filter((x) => x.door === '/opening' && x.status === 200)) {
      const answer = readOpening(JSON.parse(e.answer) as Record<string, unknown>);
      if (!answer.ready) continue;
      expect(answer.instructions.length).toBe(1);
      const handed = answer.instructions[0];
      if (!handed) continue;
      const instruction = doorInstruction(handed, creator);
      // An opening names two addresses twice: the tree, and the market, which is written to and is also the owner
      // of the notes that are spent, only read there.
      const addresses = (instruction.accounts ?? []).map((a) => a.address);
      expect(addresses.length - new Set(addresses).size).toBe(2);
      // The run's creator sent it as it was handed out, in a transaction of her own.
      const carried = sent.filter((t) => line(t.message.instructions[0]) === line(asCarried(instruction)));
      expect(carried.map((t) => [t.message.feePayer, t.message.computeUnitLimit, t.message.priorityFeeLamports]), e.body).toEqual([[creator, COMPUTE_UNITS.opening, 500n]]);
      // Nobody else can be made to sign it.
      expect(() => doorInstruction(handed, stranger)).toThrow(RangeError);
      const again = decompileMessage(new Uint8Array(ghostTransaction(instruction, envelope(creator, COMPUTE_UNITS.opening)).messageBytes));
      expect(line(again.instructions[0])).toBe(line(asCarried(instruction)));
      openings += 1;
    }
    expect(openings).toBeGreaterThanOrEqual(3);
  });
});

if (!RUN) describe('instructions and transactions against a run of the engine', () => {
  it.skip(NO_RUN, () => {});
});
V62B_FILE_18
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-ledger.test.ts" <<'V62B_FILE_19'
/**
 * The transactions this repository builds, on a ledger.
 *
 * A run of the engine starts from a set of accounts and three programs, and
 * keeps them. A local validator started from the same accounts and programs
 * is a ledger at the point where that run began. This file does again, with
 * this repository's code, what the run did there before its first market
 * opened, and then places the run's public orders:
 *
 *   - the three creations and the three deposits of a supply are built here,
 *     from what a creator knows;
 *   - the public orders are built here, from what their makers know;
 *   - the ring's registration and activation, a stranger's deposit and two
 *     fundings are the run's instructions, taken as they were.
 *
 * Every one is put into a transaction by this repository's own code, signed
 * with the run's test wallet and sent. After each, the account it wrote is
 * read from the ledger and held against what the run's ledger had there.
 *
 * It needs no proof and no service: nothing here spends a note. It runs only
 * where `GHOST_ENGINE_RUN` names the run and `GHOST_ENGINE_LEDGER` names such
 * a validator, as `http://127.0.0.1:<port>`, and only against a ledger that
 * is new: a ring is registered once. Where `GHOST_ENGINE_LEDGER_RECORD` names
 * a file, every transaction that was confirmed is written to it: its name in
 * the run, its signature, its slot, and whether its instruction was built
 * here or taken from the run. Whoever wants to can then ask the validator.
 */
import { appendFileSync } from 'node:fs';
import {
  type Address, type Instruction, type KeyPairSigner, type Signature,
  createKeyPairSignerFromPrivateKeyBytes, createSolanaRpc, getAddressDecoder, getBase64EncodedWireTransaction, getSignatureFromTransaction,
} from '@solana/kit';
import { getSolInterfaceAddress, getTreeAddress } from '@heliuslabs/spr/addresses';
import { decodeRingDepositInstructionData, ringAuthAddress } from '@heliuslabs/spr/internal';
import { ShieldedKeypair, SigningKey, X25519PublicKey, initializePoseidon } from '@heliuslabs/spr/keypair';
import { LocalShieldedKeys } from '@heliuslabs/spr/transaction';
import { beforeAll, describe, expect, it } from 'vitest';
import {
  COMPUTE_UNITS, POOL_TREE, createMarketInstruction, creationDepositInstruction, ghostTransaction, publicOrderInstruction,
} from '../shared/src/ghost-engine/instructions.js';
import { type EngineSite, type EngineWallet, derivedDepositKeys, launch } from '../shared/src/ghost-engine/index.js';
import { type MarketAddress, type OrderTerms, SOL_ASSET, depositNoteHash, marketAddress, ringElement } from '../shared/src/ghost-engine/order.js';
import { SUPPLY } from '../shared/src/ghost-engine/profile.js';
import { addSignature } from '../shared/src/signing.js';
import { decompileMessage } from '../shared/src/tx.js';
import { RUN, accountAfter, butForSlot, fixtureBytes, markets, ringAsRegistered, roles, same, script, serviceSeed, transaction, transactions, unhex, walletSeeds } from './ghost-engine-run.js';
import { ledgerAt } from './ghost-engine-stand.js';

/** Where the validator answers. */
const LEDGER: string | undefined = process.env['GHOST_ENGINE_LEDGER'] || undefined;
/** Where to write down what was confirmed, if anywhere. */
const RECORD: string | undefined = process.env['GHOST_ENGINE_LEDGER_RECORD'] || undefined;
const NO_LEDGER = 'GHOST_ENGINE_LEDGER does not name a local validator that was started from the run GHOST_ENGINE_RUN names';

const decode = getAddressDecoder();
const PROGRAM = decode.decode(new Uint8Array(32).fill(84));
const keypair = (seed: Uint8Array): ShieldedKeypair => ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(seed as never));
/**
 * Where the account of a market keeps the slot it was created in, and the pool's tree the slot of its newest
 * root: eight bytes each. The market's account is written by the GHOST program and holds that slot nowhere else.
 * The tree is written by the pool program: if that keeps the slot in further places, the test finds and counts them.
 */
const MARKET_SLOT_AT = 672;
const TREE_SLOT_AT = 120;
/** What a signature costs, in lamports. */
const SIGNATURE_FEE = 5_000n;

describe('an account of another ledger', () => {
  it('is told from the run\'s by more than the slot in it', () => {
    const run = new Uint8Array(64).map((_, i) => i);
    const slotAt = (b: Uint8Array, at: number, slot: bigint): Uint8Array => {
      const out = new Uint8Array(b);
      Buffer.from(out.buffer).writeBigUInt64LE(slot, at);
      return out;
    };
    const there = slotAt(run, 16, 77n);
    const here = slotAt(run, 16, 119n);
    expect(butForSlot(here, there, 16, 119n)).toEqual({ same: true, places: 1 });
    // The slot is not the one it landed in; a byte elsewhere is another; the length is another.
    expect(butForSlot(here, there, 16, 118n).same).toBe(false);
    expect(butForSlot(Uint8Array.from(here, (b, i) => (i === 40 ? b ^ 1 : b)), there, 16, 119n)).toMatchObject({ same: false, why: 'byte 40 is not the run\'s, and 0 more' });
    expect(butForSlot(here.subarray(1), there, 16, 119n).same).toBe(false);
    // The same slot kept in a second place, wherever it is: found only if looking for it is allowed, and counted.
    for (const second of [32, 43]) {
      const [there2, here2] = [slotAt(there, second, 77n), slotAt(here, second, 119n)];
      expect(butForSlot(here2, there2, 16, 119n).same).toBe(false);
      expect(butForSlot(here2, there2, 16, 119n, true)).toEqual({ same: true, places: 2 });
      // A second place that holds anything else than the two slots is a difference.
      expect(butForSlot(slotAt(here, second, 120n), there2, 16, 119n, true).same).toBe(false);
      expect(butForSlot(here2, slotAt(there, second, 76n), 16, 119n, true).same).toBe(false);
    }
    // Two slots whose bytes differ in more than the lowest: 255 and 256.
    expect(butForSlot(slotAt(run, 16, 256n), slotAt(run, 16, 255n), 16, 256n)).toEqual({ same: true, places: 1 });
    expect(butForSlot(slotAt(slotAt(run, 16, 256n), 50, 256n), slotAt(slotAt(run, 16, 255n), 50, 255n), 16, 256n, true)).toEqual({ same: true, places: 2 });
  });
});

describe.skipIf(!RUN || !LEDGER)('the transactions of this repository on a ledger', () => {
  const rpc = createSolanaRpc(LEDGER ?? 'http://127.0.0.1:1');
  const wallets = new Map<string, KeyPairSigner>();
  const byName = new Map<string, KeyPairSigner>();
  const service = (): ShieldedKeypair => keypair(serviceSeed());
  const marketOf = async (label: string): Promise<MarketAddress> => marketAddress(PROGRAM, decode.decode(markets()[label]?.mint ?? new Uint8Array(32)), service().viewingPublicKey().toBytes());
  const count = { sent: 0, built: 0, taken: 0 };

  const data = async (address: Address): Promise<Uint8Array | undefined> => {
    const got = await rpc.getAccountInfo(address, { encoding: 'base64', commitment: 'confirmed' }).send();
    return got.value === null ? undefined : new Uint8Array(Buffer.from(got.value.data[0], 'base64'));
  };
  const lamports = async (address: Address): Promise<bigint> => (await rpc.getBalance(address, { commitment: 'confirmed' }).send()).value;

  /** One instruction in a transaction of this repository's making, signed by the test wallet that pays, sent, and confirmed: the slot it landed in. */
  const send = async (name: string, instruction: Instruction, payer: Address, computeUnits: number, how: 'built' | 'taken' = 'built'): Promise<bigint> => {
    const signer = wallets.get(payer);
    if (!signer) throw new Error(`${name}: no test wallet of the run has the address ${payer}`);
    const latest = (await rpc.getLatestBlockhash({ commitment: 'confirmed' }).send()).value;
    const signed = await addSignature(signer, ghostTransaction(instruction, { payer, lifetime: latest, computeUnits }));
    const signature: Signature = getSignatureFromTransaction(signed);
    try {
      await rpc.sendTransaction(getBase64EncodedWireTransaction(signed), { encoding: 'base64', preflightCommitment: 'confirmed' }).send();
    } catch (error) {
      const context = JSON.stringify((error as { context?: unknown }).context ?? {}, (_, v: unknown) => (typeof v === 'bigint' ? v.toString() : v));
      throw new Error(`${name}: the validator did not take the transaction: ${(error as Error).message} ${context.slice(0, 1500)}`);
    }
    for (let i = 0; i < 600; i++) {
      const status = (await rpc.getSignatureStatuses([signature]).send()).value[0];
      if (status && (status.confirmationStatus === 'confirmed' || status.confirmationStatus === 'finalized')) {
        if (status.err !== null) throw new Error(`${name}: the transaction failed on the ledger: ${JSON.stringify(status.err, (_, v: unknown) => (typeof v === 'bigint' ? v.toString() : v))}`);
        count.sent += 1;
        count[how] += 1;
        if (RECORD) appendFileSync(RECORD, `${name}\t${signature}\t${status.slot}\t${how}\n`);
        return status.slot;
      }
      await new Promise((resolve) => setTimeout(resolve, 100));
    }
    throw new Error(`${name}: the transaction was not confirmed within a minute`);
  };

  /** The run's own instruction of that name, sent again as it was. */
  const again = async (name: string): Promise<bigint> => {
    const sent = decompileMessage(transaction(name).message);
    const instruction = sent.instructions[0];
    if (!instruction) throw new Error(`${name}: the run's transaction has no instruction`);
    return send(name, instruction, sent.feePayer, sent.computeUnitLimit ?? 0, 'taken');
  };

  const u64 = (b: Uint8Array, at: number): bigint => Buffer.from(b.subarray(at, at + 8)).readBigUInt64LE();

  /** An account of this ledger is the run's but for the slot in it: see `butForSlot`. */
  const sameButSlot = (got: Uint8Array | undefined, want: Uint8Array, at: number, slot: bigint, what: string, elsewhere?: { places: number }): void => {
    expect(got, what).toBeDefined();
    if (!got) return;
    const found = butForSlot(got, want, at, slot, elsewhere !== undefined);
    expect(found.same, `${what} is not the run's but for the slot in it: ${found.why}`).toBe(true);
    if (elsewhere) elsewhere.places = Math.max(elsewhere.places, found.places);
  };
  /** In how many places the pool's tree keeps the slot of its newest root. */
  const inTheTree = { places: 0 };

  beforeAll(async () => {
    await initializePoseidon();
    for (const [name, seed] of Object.entries(walletSeeds())) {
      const signer = await createKeyPairSignerFromPrivateKeyBytes(seed);
      wallets.set(signer.address, signer);
      byName.set(name, signer);
    }
  });

  it('finds a validator of the run\'s version, with the three programs and a ledger that is new', async () => {
    const version = await rpc.getVersion().send();
    expect(version['solana-core']).toBe('4.3.2');
    for (const program of [PROGRAM, 'ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW' as Address, 'TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA' as Address]) {
      const got = await rpc.getAccountInfo(program, { encoding: 'base64', commitment: 'confirmed' }).send();
      expect(got.value?.executable, program).toBe(true);
    }
    // A ring is registered once: on a ledger that has it already, what follows cannot be done again.
    expect(await data(await ringAuthAddress(PROGRAM)), 'this ledger already has the ring: start the validator anew').toBeUndefined();
    // Every test wallet the run's transactions were signed by is here, with lamports.
    for (const [name, signer] of byName) expect(await lamports(signer.address), name).toBeGreaterThan(0n);
  }, 120_000);

  it('brings the ring up as the run did: its registration and its activation, sent again', async () => {
    await again('registration');
    const registered = await data(await ringAuthAddress(PROGRAM));
    expect(registered && same(registered, ringAsRegistered())).toBe(true);
    await again('activation');
    const active = await data(await ringAuthAddress(PROGRAM));
    expect(active?.length).toBe(registered?.length);
    expect(active && registered && same(active, registered)).toBe(false);
  }, 120_000);

  it('creates the three markets of the run: each account is the run\'s but for the slot it was created in', async () => {
    const public_ = roles();
    const creator = byName.get('creator');
    expect(creator).toBeDefined();
    if (!creator) return;
    const ring = ringElement(PROGRAM);
    // In the order the run created them: the order of its transactions.
    const order = transactions().map((t) => /^\d{3}-create_(.+)$/.exec(t.file)?.[1]).filter((label): label is string => label !== undefined);
    expect(order.length).toBe(3);
    for (const label of order) {
      const m = markets()[label];
      expect(m, label).toBeDefined();
      if (!m) continue;
      const market = await marketOf(label);
      // The two notes the market is created for are named in its creation, before they are deposited: their
      // hidden owners are in the run's deposit, which this creator would have drawn herself.
      const supplied = decodeRingDepositInstructionData(new Uint8Array(decompileMessage(transaction(`supply_${label}`).message).instructions[0]?.data ?? []).subarray(2));
      const notes = [depositNoteHash(ring, m.mint, SUPPLY, new Uint8Array(32), supplied.deposits[0]?.ownerUtxoHash ?? new Uint8Array(0)), depositNoteHash(ring, SOL_ASSET, 1n, new Uint8Array(32), supplied.deposits[1]?.ownerUtxoHash ?? new Uint8Array(0))] as const;
      const create = createMarketInstruction(PROGRAM, creator.address, { config: { market, ring, bps: m.bps, creatorOwnerHash: unhex(public_['creator']?.ownerHash ?? ''), platformOwnerHash: unhex(public_['platform']?.ownerHash ?? '') }, notes, name: m.name, symbol: m.symbol, link: m.link });
      const slot = await send(`create_${label}`, create, creator.address, COMPUTE_UNITS.createMarket);
      sameButSlot(await data(market.account), accountAfter(`create_${label}`, 'market'), MARKET_SLOT_AT, slot, `the account of market ${label}`);
    }
  }, 120_000);

  it('deposits what the run deposited before its first market opened: after each, the tree is the run\'s', async () => {
    const creatorSeed = walletSeeds()['creator'] ?? new Uint8Array(32);
    const creator = byName.get('creator');
    expect(creator).toBeDefined();
    if (!creator) return;
    const key = service();
    const tree = getTreeAddress(POOL_TREE);
    const labels = Object.keys(markets());
    // The run's transactions up to its first door, in their order, after the ring was brought up and the markets created.
    const all = transactions().map((t) => t.file).filter((f) => /^\d{3}-/.test(f));
    const first = all.findIndex((f) => f.includes('.'));
    const before = all.slice(0, first < 0 ? all.length : first).map((f) => f.slice(4)).filter((name) => !['registration', 'activation'].includes(name) && !name.startsWith('create_'));
    expect(before.length).toBeGreaterThanOrEqual(6);
    for (const name of before) {
      let slot: bigint;
      const label = /^supply_(.+)$/.exec(name)?.[1];
      if (label !== undefined) {
        // The deposit of a market's two notes, built here: the blindings are in the bodies the service reads.
        const recorded = decodeRingDepositInstructionData(new Uint8Array(decompileMessage(transaction(name).message).instructions[0]?.data ?? []).subarray(2));
        const blindings = recorded.deposits.map((d) => key.decryptRingDeposit(d.encrypted.ciphertext, X25519PublicKey.fromBytes(d.encrypted.txViewingPublicKey), d.encrypted.salt));
        const n = BigInt(2 * labels.indexOf(label));
        const note = (i: 0 | 1) => ({ blinding: blindings[i] ?? new Uint8Array(0), context: fixtureBytes('creation-context', n + BigInt(i)), salt: fixtureBytes('creation-salt', n + BigInt(i)).subarray(16), viewTag: fixtureBytes('creation-tag', n + BigInt(i)) });
        const deposit = await creationDepositInstruction(PROGRAM, creator.address, keypair(creatorSeed), await marketOf(label), [note(0), note(1)]);
          slot = await send(name, deposit, creator.address, COMPUTE_UNITS.deposit);
      } else {
        slot = await again(name);
      }
      sameButSlot(await data(tree), accountAfter(name, 'tree'), TREE_SLOT_AT, slot, `the tree after ${name}`, inTheTree);
    }
  }, 180_000);

  it('places every public order of the run: the pool holds the lamports of each, and its maker paid them and the fee', async () => {
    const seeds = walletSeeds();
    const key = service();
    const pool = getSolInterfaceAddress();
    const tree = getTreeAddress(POOL_TREE);
    let placed = 0;
    for (const l of script().filter((x) => x.kind === 'public')) {
      const seed = seeds[l.detail['maker'] ?? ''] ?? new Uint8Array(32);
      const maker = keypair(seed);
      const wallet = byName.get(l.detail['maker'] ?? '');
      expect(wallet, l.name).toBeDefined();
      if (!wallet) continue;
      const entry = decodeRingDepositInstructionData(new Uint8Array(decompileMessage(transaction(l.name).message).instructions[0]?.data ?? []).subarray(2)).deposits[0];
      expect(entry, l.name).toBeDefined();
      if (!entry) continue;
      const body = key.decryptRingDeposit(entry.encrypted.ciphertext, X25519PublicKey.fromBytes(entry.encrypted.txViewingPublicKey), entry.encrypted.salt);
      const terms: OrderTerms = { side: 'buy', limit: BigInt(l.detail['limit'] ?? '0'), lastSlot: BigInt(l.detail['expiry'] ?? '0'), nonce: BigInt(l.detail['nonce'] ?? '0'), pay: maker.shieldedAddress() };
      const amount = BigInt(l.detail['amount'] ?? '0');
      const order = await publicOrderInstruction(PROGRAM, wallet.address, maker, { market: await marketOf(l.detail['market'] ?? ''), terms, lamports: amount, blinding: body.subarray(0, 32), salt: entry.encrypted.salt, viewTag: entry.viewTag });
      const [held, had, was] = [await lamports(pool), await lamports(wallet.address), await data(tree)];
      const slot = await send(l.name, order.instruction, wallet.address, COMPUTE_UNITS.deposit);
      expect((await lamports(pool)) - held, `${l.name}: what the pool holds more`).toBe(amount);
      expect(had - (await lamports(wallet.address)), `${l.name}: what its maker has less`).toBe(amount + SIGNATURE_FEE + BigInt(COMPUTE_UNITS.deposit / 1_000));
      // The tree took a leaf: its newest root is of this slot, and it is another tree than before.
      const now = await data(tree);
      expect(now && u64(now, TREE_SLOT_AT), l.name).toBe(slot);
      expect(now && was && same(now, was), l.name).toBe(false);
      placed += 1;
    }
    expect(placed).toBeGreaterThanOrEqual(10);
    console.log(`ledger: ${count.sent} transactions of this repository's making confirmed on the local validator, none failed: ${count.built} instructions built here (3 creations, 3 deposits of a supply, ${placed} public orders), ${count.taken} taken from the run as they were; the pool's tree keeps the slot of its newest root in ${inTheTree.places} place${inTheTree.places === 1 ? '' : 's'}`);
  }, 300_000);

  it('refuses a launch from nothing before anything is signed: the pool of this ledger does not let just anybody add a token', async () => {
    const alice = byName.get('alice');
    expect(alice).toBeDefined();
    if (!alice) return;
    const keys = keypair(walletSeeds()['alice'] ?? new Uint8Array(32));
    let signed = 0;
    const wallet: EngineWallet = {
      address: alice.address,
      shielded: keys.shieldedAddress(),
      depositKeys: derivedDepositKeys(LocalShieldedKeys.fromKeypair(keys)),
      sign(transaction) {
        signed += 1;
        return addSignature(alice, transaction);
      },
    };
    // A site that must not be asked anything: the launch stops before it has a reason to.
    const never = (): never => {
      throw new Error('the site was asked');
    };
    const site: EngineSite = { config: never, market: never, quote: never, opening: never, register: never, askForFees: never };
    const before = await lamports(alice.address);
    const refused = await launch(wallet, ledgerAt(LEDGER ?? ''), site, { program: PROGRAM, service: service().shieldedAddress(), platform: keypair(walletSeeds()['platform'] ?? new Uint8Array(32)).shieldedAddress() }, { name: 'No Launch', symbol: 'NOPE', link: '', bps: 200 }).catch((error: unknown) => error);
    expect(refused).toMatchObject({ name: 'FlowError', code: 'POOL_CLOSED_TO_NEW_TOKENS', step: 'token' });
    expect([signed, await lamports(alice.address)]).toEqual([0, before]);
  });
});

if (!RUN || !LEDGER) describe('the transactions of this repository on a ledger', () => {
  it.skip(NO_LEDGER, () => {});
});
V62B_FILE_19
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-service.test.ts" <<'V62B_FILE_20'
/**
 * The launchpad and the service together, on a ledger.
 *
 * A local validator started from the accounts and programs a run of the
 * engine started from, and beside it the engine's service as a process of its
 * own, reading that ledger. This file does, with this repository's code, the
 * public path of a market from its creation to its first fills:
 *
 *   - a creator creates a market the run does not have, with what she draws
 *     herself, and deposits its supply;
 *   - she asks this site for the opening, which the service makes, and sends
 *     it;
 *   - a trader asks this site what a purchase would get, and makes a public
 *     order;
 *   - whoever runs the service lets it work: it fills the order, with its
 *     proofs, and pays the creator's share when she asks for it.
 *
 * Everything the public would ask goes through this site's own routes, over
 * real HTTP, to the service's door. What the service shows of the market
 * after each fill is held against this repository's own arithmetic: the
 * price is where the launch profile says that purchase moves it.
 *
 * The service makes the proofs. Nothing here does. It runs only where
 * `GHOST_ENGINE_RUN` names the run, `GHOST_ENGINE_LEDGER` a validator that
 * was started anew from it, `GHOST_ENGINE_SERVICE` the service's program,
 * built from that run's sources, `GHOST_ENGINE_RELATION` a copy of the run's
 * folder of the market relation, `GHOST_ENGINE_REFUND` one of its folder of
 * the refund relation, and `GHOST_ENGINE_SERVICE_HOME` a folder
 * this test may fill: the service's work, and what it says, are left there.
 * Where `GHOST_ENGINE_LEDGER_RECORD` names a file, every transaction this file
 * sent and saw confirmed is written to it: what it was, its signature, its
 * slot. Whoever wants to can then ask the validator.
 */
import { type ChildProcess, spawn } from 'node:child_process';
import { appendFileSync, chmodSync, copyFileSync, mkdirSync, openSync } from 'node:fs';
import type { AddressInfo } from 'node:net';
import { join } from 'node:path';
import { createInterface } from 'node:readline';
import {
  type Address, type Instruction, type KeyPairSigner, type Signature,
  createKeyPairSignerFromPrivateKeyBytes, createSolanaRpc, getAddressDecoder, getAddressEncoder, getBase64EncodedWireTransaction, getSignatureFromTransaction,
} from '@solana/kit';
import { ShieldedKeypair, SigningKey, initializePoseidon } from '@heliuslabs/spr/keypair';
import express from 'express';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { ghostEngineRouter } from '../server/src/ghost-engine.js';
import { RateLimiter } from '../server/src/http.js';
import { type GhostDoors, type DoorInstruction, ghostDoors } from '../shared/src/ghost-engine/doors.js';
import { drawBlinding, drawCreationNote, drawNonce, drawSalt, drawViewTag } from '../shared/src/ghost-engine/draw.js';
import { COMPUTE_UNITS, doorInstruction, ghostTransaction, marketCreationInstructions, publicOrderInstruction } from '../shared/src/ghost-engine/instructions.js';
import type { MarketAddress } from '../shared/src/ghost-engine/order.js';
import { FEE_TIERS_BPS, START_VALUATION, type MarketState, type Phase, fill, openingState, quoteOfView, roundedDown, valuationOf } from '../shared/src/ghost-engine/profile.js';
import { addSignature } from '../shared/src/signing.js';
import { decompileMessage } from '../shared/src/tx.js';
import { RUN, hex, markets, roles, serviceSeed, transaction, unhex, walletSeeds } from './ghost-engine-run.js';

const LEDGER: string | undefined = process.env['GHOST_ENGINE_LEDGER'] || undefined;
const SERVICE: string | undefined = process.env['GHOST_ENGINE_SERVICE'] || undefined;
const RELATION: string | undefined = process.env['GHOST_ENGINE_RELATION'] || undefined;
const REFUND: string | undefined = process.env['GHOST_ENGINE_REFUND'] || undefined;
const HOME: string | undefined = process.env['GHOST_ENGINE_SERVICE_HOME'] || undefined;
const RECORD: string | undefined = process.env['GHOST_ENGINE_LEDGER_RECORD'] || undefined;
const ALL = Boolean(RUN && LEDGER && SERVICE && RELATION && REFUND && HOME);
const NOT_ALL = 'the run, a validator started from it, the service built from it, a copy of each of its two relations and a folder for the service are not all named';

const decode = getAddressDecoder();
const PROGRAM = decode.decode(new Uint8Array(32).fill(84));
const keypair = (seed: Uint8Array): ShieldedKeypair => ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(seed as never));
const SOL = 1_000_000_000n;
/** The least fee the engine's runs start the service with, in lamports: an order whose fee would be less is not filled. */
const LEAST_FEE = 30_000n;
/**
 * How the service of this file shows a market: as it stood when the last step ended, a step being so many slots,
 * and rounded down to so many digits. A quote is made from what is shown; a fill from the market as it is.
 */
const STEP_SLOTS = 8;
const DIGITS = 3;

describe.skipIf(!ALL)('the launchpad and the service on a ledger', () => {
  const rpc = createSolanaRpc(LEDGER ?? 'http://127.0.0.1:1');
  const wallets = new Map<string, KeyPairSigner>();
  const byName = new Map<string, KeyPairSigner>();
  const service = (): ShieldedKeypair => keypair(serviceSeed());
  let child: ChildProcess | undefined;
  let operator: GhostDoors | undefined;
  let site = '';
  let closeSite: (() => Promise<void>) | undefined;
  /** What the service shows of a market that stands in `of`: the phase, and the valuation rounded down. */
  const viewOf = (of: MarketState): { phase: Phase; valuation: bigint } => ({ phase: of.phase, valuation: roundedDown(valuationOf(of), DIGITS) });
  /** The market this file creates, and where the launch profile says it stands. */
  let market: MarketAddress | undefined;
  let mint = '';
  let bps = 0n;
  let state: MarketState = openingState();
  const count = { sent: 0, fills: 0, claims: 0 };
  /** How far this file has come. Each step needs the one before it: one that did not get through fails the rest at once. */
  let reached = 0;
  const cameAfter = (step: number): void => expect(reached, 'an earlier step of this file did not get through').toBe(step);

  const slotNow = async (): Promise<bigint> => rpc.getSlot({ commitment: 'confirmed' }).send();
  const data = async (address: Address): Promise<Uint8Array | undefined> => {
    const got = await rpc.getAccountInfo(address, { encoding: 'base64', commitment: 'confirmed' }).send();
    return got.value === null ? undefined : new Uint8Array(Buffer.from(got.value.data[0], 'base64'));
  };

  /** One instruction in a transaction of this repository's making, signed by the test wallet that pays, sent, and confirmed. */
  const send = async (name: string, instruction: Instruction, payer: Address, computeUnits: number): Promise<bigint> => {
    const signer = wallets.get(payer);
    if (!signer) throw new Error(`${name}: no test wallet of the run has the address ${payer}`);
    const latest = (await rpc.getLatestBlockhash({ commitment: 'confirmed' }).send()).value;
    const signed = await addSignature(signer, ghostTransaction(instruction, { payer, lifetime: latest, computeUnits }));
    const signature: Signature = getSignatureFromTransaction(signed);
    try {
      await rpc.sendTransaction(getBase64EncodedWireTransaction(signed), { encoding: 'base64', preflightCommitment: 'confirmed' }).send();
    } catch (error) {
      const context = JSON.stringify((error as { context?: unknown }).context ?? {}, (_, v: unknown) => (typeof v === 'bigint' ? v.toString() : v));
      throw new Error(`${name}: the validator did not take the transaction: ${(error as Error).message} ${context.slice(0, 1500)}`);
    }
    for (let i = 0; i < 600; i++) {
      const status = (await rpc.getSignatureStatuses([signature]).send()).value[0];
      if (status && (status.confirmationStatus === 'confirmed' || status.confirmationStatus === 'finalized')) {
        if (status.err !== null) throw new Error(`${name}: the transaction failed on the ledger: ${JSON.stringify(status.err, (_, v: unknown) => (typeof v === 'bigint' ? v.toString() : v))}`);
        count.sent += 1;
        if (RECORD) appendFileSync(RECORD, `${name}\t${signature}\t${status.slot}\n`);
        return status.slot;
      }
      await new Promise((resolve) => setTimeout(resolve, 100));
    }
    throw new Error(`${name}: the transaction was not confirmed within a minute`);
  };
  const again = async (name: string): Promise<bigint> => {
    const sent = decompileMessage(transaction(name).message);
    const instruction = sent.instructions[0];
    if (!instruction) throw new Error(`${name}: the run's transaction has no instruction`);
    return send(name, instruction, sent.feePayer, sent.computeUnitLimit ?? 0);
  };

  /** What this site answers, over HTTP. */
  const get = async (path: string): Promise<Record<string, unknown>> => (await (await fetch(`${site}${path}`)).json()) as Record<string, unknown>;
  const post = async (path: string, body: unknown): Promise<Record<string, unknown>> =>
    (await (await fetch(`${site}${path}`, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) })).json()) as Record<string, unknown>;
  /** Asks this site for the market until it shows what is waited for, or a minute has passed: the site keeps an answer for a moment. */
  const shown = async (until: (m: Record<string, unknown>) => boolean): Promise<Record<string, unknown>> => {
    let last: Record<string, unknown> = {};
    for (let i = 0; i < 120; i++) {
      last = await get(`/market/${mint}`);
      if (until(last)) return last;
      await new Promise((resolve) => setTimeout(resolve, 500));
    }
    return last;
  };

  beforeAll(async () => {
    await initializePoseidon();
    for (const [name, seed] of Object.entries(walletSeeds())) {
      const signer = await createKeyPairSignerFromPrivateKeyBytes(seed);
      wallets.set(signer.address, signer);
      byName.set(name, signer);
    }
  });

  afterAll(async () => {
    if (closeSite) await closeSite();
    if (child && child.exitCode === null) {
      const ended = new Promise((resolve) => child?.once('exit', resolve));
      child.kill('SIGTERM');
      await Promise.race([ended, new Promise((resolve) => setTimeout(resolve, 5_000))]);
      if (child.exitCode === null) child.kill('SIGKILL');
    }
  });

  /** Does the node hand out the block of a slot? One it has confirmed and cannot read back is answered with nothing. */
  const handsOut = async (slot: bigint): Promise<boolean> => {
    const asked = await fetch(LEDGER ?? '', {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ jsonrpc: '2.0', id: 1, method: 'getBlock', params: [Number(slot), { encoding: 'json', transactionDetails: 'none', rewards: false, commitment: 'confirmed', maxSupportedTransactionVersion: 1 }] }),
    });
    const answer = (await asked.json()) as { result?: unknown };
    return answer.result !== undefined && answer.result !== null;
  };

  it('brings the ring up, starts the service beside the ledger, and puts this site in front of its door', async () => {
    cameAfter(0);
    expect((await rpc.getVersion().send())['solana-core']).toBe('4.3.2');
    // The first slot the service reads. A local validator begins with a jump to its first slot, and the block
    // right after the jump is one it never hands out: the service would wait for it and give up. So the service
    // begins at a slot whose block the node does hand out, and everything this file does comes after it.
    let first = (await slotNow()) + 1n;
    for (let waited = 0; ; waited++) {
      if ((await slotNow()) > first && (await handsOut(first))) break;
      if ((await slotNow()) > first + 2n) first += 1n;
      expect(waited, 'the validator hands out no block').toBeLessThan(600);
      await new Promise((resolve) => setTimeout(resolve, 100));
    }
    await again('registration');
    await again('activation');
    // The service: its master secret in a file nobody else can read, the platform's address, the circuit tool and
    // the market relation, a folder for its work, the least fee, its node, the first slot it reads, how often it
    // looks at a delivery and at its door, its door on a port of its own choosing, no work unless it is asked, the
    // step and the digits of what it shows, and no indexer: on a ledger this young the first tree of spent notes
    // is the ledger's.
    const home = HOME ?? '';
    const run = RUN ?? '';
    mkdirSync(join(home, 'work'), { recursive: true });
    copyFileSync(join(run, 'fixtures', 'master.txt'), join(home, 'master.txt'));
    chmodSync(join(home, 'master.txt'), 0o600);
    const platform = keypair(walletSeeds()['platform'] ?? new Uint8Array(32)).shieldedAddress();
    const said = openSync(join(home, 'service.stderr.txt'), 'a');
    child = spawn(
      SERVICE ?? '',
      [join(home, 'master.txt'), hex(platform.toBytes()), join(run, 'tools', 'xark'), RELATION ?? '', join(home, 'work'), LEAST_FEE.toString(), LEDGER ?? '', first.toString(), '100', '127.0.0.1:0', '0', STEP_SLOTS.toString(), DIGITS.toString(), '-', REFUND ?? ''],
      { env: { PATH: process.env['PATH'] ?? '', HOME: home, LANG: 'C.UTF-8', ZOLANA_PROVER_URL: 'http://127.0.0.1:3001', NO_PROXY: '127.0.0.1,localhost', no_proxy: '127.0.0.1,localhost' }, stdio: ['ignore', 'pipe', said] },
    );
    const ready = await new Promise<string>((resolve, reject) => {
      const lines = createInterface({ input: child?.stdout ?? process.stdin });
      const late = setTimeout(() => reject(new Error('the service did not say that it is ready within two minutes: see service.stderr.txt in its folder')), 120_000);
      lines.once('line', (line) => {
        clearTimeout(late);
        resolve(line);
      });
      child?.once('exit', (code) => reject(new Error(`the service ended before it was ready (it gave ${code}): see service.stderr.txt in its folder`)));
    });
    const door = /^READY door=(127\.0\.0\.1:\d+) wallet=([0-9a-f]{64}) address=([0-9a-f]{198})$/.exec(ready);
    expect(door, ready).not.toBeNull();
    // The service is the wallet and the address its master secret makes it: the keys this repository derives from
    // the same secret are the same keys.
    expect(door?.[2]).toBe(roles()['service']?.solana);
    expect(door?.[3]).toBe(hex(service().shieldedAddress().toBytes()));
    operator = ghostDoors({ baseUrl: `http://${door?.[1]}`, timeoutMs: 300_000 });
    const status = await operator.status();
    expect([status.markets, status.open, status.orders]).toEqual([0n, 0n, 0n]);
    // This site, with nothing but the address of the service's door.
    const app = express();
    app.use('/api/ghost-engine', ghostEngineRouter(`http://${door?.[1]}`, new RateLimiter()));
    const server = app.listen(0, '127.0.0.1');
    await new Promise<void>((resolve, reject) => {
      server.once('listening', resolve);
      server.once('error', reject);
    });
    site = `http://127.0.0.1:${(server.address() as AddressInfo).port}/api/ghost-engine`;
    closeSite = () => new Promise<void>((resolve, reject) => server.close((error) => (error ? reject(error) : resolve())));
    expect((await get('/profile'))['supply']).toBeDefined();
    reached = 1;
  }, 300_000);

  it('creates a market the run does not have, and is told that it cannot be opened before its supply is there', async () => {
    cameAfter(1);
    const creator = byName.get('creator');
    expect(creator).toBeDefined();
    if (!creator) return;
    // A mint of the run's ledger, whose supply the creator holds; a fee the run did not give it; notes drawn here.
    const [label, of] = Object.entries(markets())[1] ?? ['', undefined];
    expect(of, label).toBeDefined();
    if (!of) return;
    const tier = FEE_TIERS_BPS.find((t) => t !== of.bps) ?? FEE_TIERS_BPS[0];
    bps = BigInt(tier);
    mint = hex(of.mint);
    const made = await marketCreationInstructions(PROGRAM, creator.address, keypair(walletSeeds()['creator'] ?? new Uint8Array(32)), {
      mint: decode.decode(of.mint),
      bps: tier,
      name: 'Launchpad Test',
      symbol: 'LPTEST',
      link: '',
      serviceViewingKey: service().viewingPublicKey().toBytes(),
      platformOwnerHash: unhex(roles()['platform']?.ownerHash ?? ''),
      notes: [drawCreationNote(), drawCreationNote()],
    });
    market = made.market;
    expect(await get(`/market/${mint}`)).toEqual({ shown: false, why: 'no_such_market' });
    await send('create', made.create, creator.address, COMPUTE_UNITS.createMarket);
    expect(await shown((m) => m['why'] === 'not_open')).toEqual({ shown: false, why: 'not_open' });
    const early = await get(`/opening/${mint}`);
    expect(early['ready']).toBe(false);
    await send('supply', made.deposit, creator.address, COMPUTE_UNITS.deposit);
    expect(new Uint8Array(getAddressEncoder().encode(made.market.account)).length).toBe(32);
    reached = 2;
  }, 300_000);

  it('opens it: the opening the service makes, asked for through this site and sent by the creator', async () => {
    cameAfter(2);
    const creator = byName.get('creator');
    expect(creator && market).toBeDefined();
    if (!creator || !market) return;
    const answer = await get(`/opening/${mint}`);
    expect(answer['ready'], JSON.stringify(answer).slice(0, 300)).toBe(true);
    const handed = (answer['instructions'] as DoorInstruction[] | undefined) ?? [];
    expect(handed.length).toBe(1);
    const before = await data(market.account);
    const first = handed[0];
    if (!first) return;
    await send('opening', doorInstruction(first, creator.address), creator.address, COMPUTE_UNITS.opening);
    const after = await data(market.account);
    expect(before && after && hex(before) !== hex(after)).toBe(true);
    // The public is shown the market as it is opened: on the curve, the whole supply worth 30 SOL.
    expect(await shown((m) => m['shown'] === true)).toEqual({ shown: true, slot: expect.stringMatching(/^[0-9]+$/), phase: 'curve', valuation: START_VALUATION.toString(), progress: 0 });
    expect(await get(`/opening/${mint}`)).toEqual({ ready: false, why: 'the_market_is_open' });
    state = openingState();
    reached = 3;
  }, 300_000);

  /** A public order by one of the run's test wallets, with what this file draws; then a turn of the service, which fills it. */
  const buy = async (who: string, lamports: bigint): Promise<void> => {
    const wallet = byName.get(who);
    expect(wallet && market && operator, who).toBeDefined();
    if (!wallet || !market || !operator) return;
    const maker = keypair(walletSeeds()[who] ?? new Uint8Array(32));
    // What this site says the purchase would get is what this repository computes from what is shown: the market
    // as it stood when the last step ended, rounded.
    const view = viewOf(state);
    const was = await shown((m) => m['valuation'] === view.valuation.toString());
    expect(was['valuation']).toBe(view.valuation.toString());
    const quote = await get(`/quote/${mint}?side=buy&amount=${lamports}`);
    const own = quoteOfView(view, bps, 'buy', lamports, LEAST_FEE);
    expect(own.quoted).toBe(true);
    if (!own.quoted) return;
    expect(quote).toEqual({ quoted: true, estimate: true, out: own.out.toString(), fee: own.fee.toString(), price: own.price.toString(), change: own.change.toString(), graduates: own.graduates });
    // The fill itself is made from the market as it is, which this file knows because it made every order so far.
    // The price of a fill is the least limit it accepts: with any limit below it the order would not be filled.
    const filled = fill(state, bps, 'buy', lamports);
    expect(filled).not.toBeNull();
    if (!filled) return;
    const order = await publicOrderInstruction(PROGRAM, wallet.address, maker, {
      market,
      terms: { side: 'buy', limit: filled.price, lastSlot: (await slotNow()) + 5_000n, nonce: drawNonce(), pay: maker.shieldedAddress() },
      lamports,
      blinding: drawBlinding(),
      salt: drawSalt(),
      viewTag: drawViewTag(),
    });
    await send(`order_of_${who}`, order.instruction, wallet.address, COMPUTE_UNITS.deposit);
    const turn = await operator.work();
    expect(turn, 'what the service said of its turn').toMatch(/(^| )delivered=fill-/);
    count.fills += 1;
    state = filled.next;
    // When the step has ended, the public is shown where the launch profile puts the market after that purchase.
    expect(viewOf(state).valuation).toBeGreaterThan(view.valuation);
    const now = await shown((m) => m['valuation'] !== was['valuation']);
    expect(now['valuation']).toBe(viewOf(state).valuation.toString());
  };

  it('fills a purchase: the estimate is this repository\'s own, and the price moves to where the launch profile puts it', async () => {
    cameAfter(3);
    await buy('bob', 2n * SOL);
    reached = 4;
  }, 600_000);

  it('fills a second purchase, of another trader, from where the first left the market', async () => {
    cameAfter(4);
    await buy('carol', SOL / 2n);
    expect(valuationOf(state)).toBeGreaterThan(START_VALUATION);
    reached = 5;
  }, 600_000);

  it('pays the creator her share of the fees when she asks for it through this site, and the price does not move', async () => {
    cameAfter(5);
    expect(operator).toBeDefined();
    if (!operator) return;
    // The service pays a share to an address it has been told: the market's account holds only what the address
    // commits to. So the creator gives this site her shielded address first.
    const creator = keypair(walletSeeds()['creator'] ?? new Uint8Array(32)).shieldedAddress();
    expect(await post('/register', { address: hex(creator.toBytes()) })).toEqual({ registered: true });
    expect(await post('/claim', { market: mint })).toEqual({ claim: 'queued' });
    const turn = await operator.work();
    expect(turn, 'what the service said of its turn').toMatch(/(^| )delivered=claim-[0-9a-f]+-creator-/);
    count.claims += 1;
    // Fees are owed on two ledgers and are no part of any price.
    await new Promise((resolve) => setTimeout(resolve, 400 * (STEP_SLOTS + 2) + 2_500));
    expect((await get(`/market/${mint}`))['valuation']).toBe(viewOf(state).valuation.toString());
    const bob = keypair(walletSeeds()['bob'] ?? new Uint8Array(32)).shieldedAddress();
    expect(await post('/register', { address: hex(bob.toBytes()) })).toEqual({ registered: true });
    const status = await operator.status();
    expect([status.markets, status.open, status.orders]).toEqual([1n, 1n, 0n]);
    console.log(`service: ${count.sent} transactions of this repository's making confirmed, among them the creation of a market at ${bps} hundredths of a percent, its supply and its opening; the service filled ${count.fills} public orders and paid ${count.claims} fee ledger; the valuation it shows, in steps of ${STEP_SLOTS} slots and rounded to ${DIGITS} digits, went from ${START_VALUATION} to ${viewOf(state).valuation}, which is what this repository computes`);
  }, 600_000);
});

if (!ALL) describe('the launchpad and the service on a ledger', () => {
  it.skip(NOT_ALL, () => {});
});
V62B_FILE_20
mkdir -p "$C/repo/shared/src/ghost-engine"
cat > "$C/repo/shared/src/ghost-engine/mint.ts" <<'V62B_FILE_21'
/**
 * The mint of a launch, and the pool's own account for its token.
 *
 * The GHOST program creates a market only for a mint that is exactly what a
 * launch needs: of the first token program, six decimals, the whole supply
 * minted, nobody able to freeze an account, and its creator still able to
 * mint. The program takes that ability away in the instruction that creates
 * the market: from then on the supply is final.
 *
 * And the shielded pool takes a token in only once it holds an account of
 * its own for that token, which the pool calls an SPL interface. It is
 * created once for each mint, by an instruction of the pool. Whether just
 * anybody may send that instruction is a switch in the pool's
 * configuration; where it is off, only the pool's own authority can.
 *
 * This file builds both, as instructions for one transaction that the
 * creator alone signs: the mint is an account at an address made from her
 * own address and a seed, so that no second key has to sign for it.
 */
import { type Address, type Instruction, address, getAddressDecoder } from '@solana/kit';
import { getProtocolConfigAddress, getSplAssetRegistryAddress, getSplAssetVaultAddress } from '@heliuslabs/spr/addresses';
import { getCreateSplInterfaceInstructionAsync } from '@heliuslabs/spr/instructions';
import { SHIELDED_POOL_PROGRAM_ID, decodeProtocolConfig, decodeSplAssetRegistry } from '@heliuslabs/spr/interface';
import {
  createAssociatedTokenAccountIdempotentInstruction, createInitializeMint2Instruction, createMintToInstruction, getAssociatedTokenAddressSync,
} from '@solana/spl-token';
import { PublicKey, SystemProgram } from '@solana/web3.js';
import { fromLegacyInstructions } from '../tx.js';
import { TOKEN_PROGRAM } from './instructions.js';
import { SUPPLY } from './profile.js';

/** The bytes of a mint of the first token program. */
export const MINT_BYTES = 82;
/** The decimals of every market's token: a thousand million tokens are the whole supply. */
export const MINT_DECIMALS = 6;
/** The characters of a mint's seed: as many as the system program takes. */
export const MINT_SEED_LENGTH = 32;

/** The address of a launch's mint: made from its creator's address and a seed, for the token program. */
export async function launchMintAddress(creator: Address, seed: string): Promise<Address> {
  if (!/^[0-9a-z]{1,32}$/.test(seed)) throw new RangeError('a seed is 1 to 32 digits and small letters');
  return address((await PublicKey.createWithSeed(new PublicKey(creator), seed, new PublicKey(TOKEN_PROGRAM))).toBase58());
}

/** A launch's mint, as instructions. */
export interface LaunchMint {
  readonly mint: Address;
  /** The creator's own token account for the mint, which holds the whole supply until she deposits it. */
  readonly tokenAccount: Address;
  /**
   * Four instructions, in this order: the account of the mint, the mint
   * itself, the creator's token account for it, and the whole supply minted
   * into that account. The creator signs and pays; nobody else signs.
   */
  readonly instructions: readonly Instruction[];
}

/**
 * The instructions that make the mint of a launch. `rent` is what an account
 * of `MINT_BYTES` bytes must hold to stay, in lamports, as the ledger says.
 * After them the mint is what `readLaunchMint` calls ready for its creator.
 */
export async function launchMintInstructions(creator: Address, seed: string, rent: bigint): Promise<LaunchMint> {
  if (rent <= 0n || rent > 10_000_000_000n) throw new RangeError('the rent of a mint is an amount');
  const mint = await launchMintAddress(creator, seed);
  const [owner, mintKey, program] = [new PublicKey(creator), new PublicKey(mint), new PublicKey(TOKEN_PROGRAM)];
  const tokenAccount = getAssociatedTokenAddressSync(mintKey, owner, false, program);
  const instructions = fromLegacyInstructions([
    SystemProgram.createAccountWithSeed({ fromPubkey: owner, newAccountPubkey: mintKey, basePubkey: owner, seed, lamports: Number(rent), space: MINT_BYTES, programId: program }),
    // No freeze authority: the program refuses a mint whose accounts somebody could freeze.
    createInitializeMint2Instruction(mintKey, MINT_DECIMALS, owner, null, program),
    createAssociatedTokenAccountIdempotentInstruction(owner, tokenAccount, owner, mintKey, program),
    createMintToInstruction(mintKey, tokenAccount, owner, SUPPLY, [], program),
  ]);
  return { mint, tokenAccount: address(tokenAccount.toBase58()), instructions };
}

/** What a mint is for a launch: ready, with who may still mint, or why it is not. */
export type LaunchMintState =
  | { readonly ready: true; readonly authority: Address | null }
  | { readonly ready: false; readonly why: 'not_a_mint' | 'not_initialized' | 'decimals' | 'supply' | 'can_freeze' };

/**
 * A mint's account, read as the GHOST program reads it before it creates a
 * market. `authority` is who may still mint: the creator, before the market
 * is created; nobody, after.
 */
export function readLaunchMint(data: Uint8Array): LaunchMintState {
  if (data.length !== MINT_BYTES) return { ready: false, why: 'not_a_mint' };
  const view = new DataView(data.buffer, data.byteOffset, data.byteLength);
  if (data[45] !== 1) return { ready: false, why: 'not_initialized' };
  if (data[44] !== MINT_DECIMALS) return { ready: false, why: 'decimals' };
  if (view.getBigUint64(36, true) !== SUPPLY) return { ready: false, why: 'supply' };
  if (view.getUint32(46, true) !== 0) return { ready: false, why: 'can_freeze' };
  const may = view.getUint32(0, true);
  if (may !== 0 && may !== 1) return { ready: false, why: 'not_a_mint' };
  return { ready: true, authority: may === 1 ? getAddressDecoder().decode(data.subarray(4, 36)) : null };
}

/** The shielded pool's program. */
export const POOL: Address = SHIELDED_POOL_PROGRAM_ID;

/**
 * The account in which the pool keeps the number it gave a token when it took the token in. A note names its token
 * by that number to whoever reads it, and the pool's SDK resolves the number through this record.
 */
export async function poolNumberAddress(mint: Address): Promise<Address> {
  return getSplAssetRegistryAddress(mint);
}

/**
 * The pool's number for a token, read from the account at `poolNumberAddress(mint)`: `null` where the bytes are no
 * such record, or a record of another mint. The pool numbers SOL 1 and its tokens from 2. Only the pool's program
 * can put an account at that address, so the bytes are the pool's own.
 */
export function readPoolNumber(data: Uint8Array, mint: Address): bigint | null {
  try {
    const record = decodeSplAssetRegistry(data);
    return record.mint === mint && record.assetId >= 2n ? record.assetId : null;
  } catch {
    return null;
  }
}

/** The pool's own account for a token: where the pool keeps what was deposited of it. */
export async function poolAccountAddress(mint: Address): Promise<Address> {
  return getSplAssetVaultAddress(mint);
}

/** The account of the pool's configuration, which says who may create the pool's account for a token. */
export async function poolConfigAddress(): Promise<Address> {
  return getProtocolConfigAddress();
}

/**
 * Whether the pool lets anybody create its account for a token, read from
 * the account of the pool's configuration. Where it does not, only the
 * pool's own authority can, and a token nobody has brought to the pool yet
 * cannot be launched.
 */
export function anybodyMayAddATokenToThePool(poolConfig: Uint8Array): boolean {
  return decodeProtocolConfig(poolConfig).splInterfaceCreationIsPermissionless === true;
}

/**
 * The instruction of the pool that creates its account for a token. `payer`
 * signs and pays what the two accounts it creates must hold. It fails where
 * the pool already has the account, and where the pool does not let anybody
 * create one.
 */
export async function poolAccountInstruction(payer: Address, mint: Address): Promise<Instruction> {
  const made = await getCreateSplInterfaceInstructionAsync({ authority: payer, mint, tokenProgram: TOKEN_PROGRAM });
  // The pool's SDK may hand out a signer for the payer. An instruction of this file names addresses only.
  return { programAddress: made.programAddress, accounts: (made.accounts ?? []).map((a) => ({ address: a.address, role: a.role })), data: new Uint8Array(made.data ?? new Uint8Array()) };
}
V62B_FILE_21
mkdir -p "$C/repo/shared/src/ghost-engine"
cat > "$C/repo/shared/src/ghost-engine/site.ts" <<'V62B_FILE_22'
/**
 * This site's own routes to the GHOST engine, as a page asks them.
 *
 * The service that runs the markets knows nobody; this site stands between
 * it and the public (`server/src/ghost-engine.ts`). This file is the other
 * end of that: what a page, or a test, asks this site, and how it reads what
 * comes back. Amounts travel as text and are whole numbers here: lamports,
 * and base units of a token.
 *
 * Nothing that comes back is taken on trust for what matters. What a market
 * is shown to be worth and what an order would get are estimates, and an
 * order names its own limit. An instruction the site hands on for a creator
 * to sign is checked before it is signed (`doorInstruction`).
 */
import { type Address, address, getAddressEncoder } from '@solana/kit';
import { ShieldedAddress } from '@heliuslabs/spr/keypair';
import { type DoorInstruction, readOpening } from './doors.js';
import type { Phase, Side } from './profile.js';

export type ShownMarket = { shown: true; slot: bigint; phase: Phase; valuation: bigint; progress: number } | { shown: false; why: 'no_such_market' | 'not_open' };
export type Estimate = { quoted: true; out: bigint; fee: bigint; price: bigint; change: bigint; graduates: boolean } | { quoted: false; why: string };
export type Opening = { ready: true; instructions: readonly DoorInstruction[] } | { ready: false; why: string };
/** What came of asking that a creator's fees be paid out. */
export type FeesAsked = 'queued' | 'asked_before' | 'no_such_ledger' | 'no_such_market';

/** What a wallet has to know of the engine before it can send it anything. All of it is public. */
export interface EngineConfig {
  /** The GHOST program. */
  readonly program: Address;
  /** The shielded address of the service that runs the program's markets: orders are encrypted to its viewing key. */
  readonly service: ShieldedAddress;
  /** The shielded address the program pays the platform's share of every fee to. */
  readonly platform: ShieldedAddress;
}

/** The site did not have an answer: the engine is not connected, did not answer, or the question was none. */
export class EngineUnavailable extends Error {
  constructor(readonly code: string, message: string) {
    super(message);
    this.name = 'EngineUnavailable';
  }
}

/** This site's routes to the engine. */
export interface EngineSite {
  /** What a wallet has to know of the engine. Throws `EngineUnavailable` where the site has not been told. */
  config(): Promise<EngineConfig>;
  market(mint: string): Promise<ShownMarket>;
  quote(mint: string, side: Side, amount: bigint): Promise<Estimate>;
  /** The opening of a market, for its creator to sign and send. The service makes it when it is asked. */
  opening(mint: string): Promise<Opening>;
  /** Tells the service a shielded address, so that it can pay it and read the orders that name it. */
  register(shielded: ShieldedAddress): Promise<boolean>;
  /** Asks that the fees owed to a market's creator be paid out. They are paid to the address the market was created with. */
  askForFees(mint: string): Promise<FeesAsked>;
}

/** A mint as the engine's doors take it: 32 bytes in hex. Throws for what is no address. */
export function mintHex(mint: string): string {
  const bytes = getAddressEncoder().encode(address(mint.trim()) as Address);
  return Array.from(bytes, (b) => b.toString(16).padStart(2, '0')).join('');
}

const whole = (value: unknown): bigint => (typeof value === 'string' && /^(0|[1-9][0-9]*)$/.test(value) ? BigInt(value) : 0n);
const unhex = (text: string): Uint8Array => Uint8Array.from(text.match(/../g) ?? [], (pair) => Number.parseInt(pair, 16));

export interface EngineSiteOptions {
  /** Where the routes are: `/api/ghost-engine` on a page of this site. */
  readonly baseUrl: string;
  /** `fetch`, for tests. */
  readonly fetch?: typeof fetch;
}

/** A client of this site's routes to the engine. */
export function engineSite(options: EngineSiteOptions): EngineSite {
  const base = options.baseUrl.replace(/\/+$/, '');
  const send: typeof fetch = options.fetch ?? ((input, init) => fetch(input, init));
  async function ask(path: string, body?: unknown): Promise<Record<string, unknown>> {
    let response: Response;
    try {
      response = await send(`${base}${path}`, body === undefined ? { headers: { accept: 'application/json' } } : { method: 'POST', headers: { accept: 'application/json', 'content-type': 'application/json' }, body: JSON.stringify(body) });
    } catch {
      throw new EngineUnavailable('NO_ANSWER', 'This site did not answer.');
    }
    const answer = (await response.json().catch(() => ({}))) as { error?: { code?: string; message?: string } } & Record<string, unknown>;
    if (!response.ok) throw new EngineUnavailable(answer.error?.code ?? 'NO_ANSWER', answer.error?.message ?? 'The GHOST engine did not answer.');
    return answer;
  }
  return {
    async config() {
      const o = await ask('/config');
      const [program, service, platform] = [o['program'], o['service'], o['platform']];
      if (typeof program !== 'string' || typeof service !== 'string' || typeof platform !== 'string' || !/^[0-9a-f]{198}$/.test(service) || !/^[0-9a-f]{198}$/.test(platform)) {
        throw new EngineUnavailable('BAD_CONFIG', 'This site did not say where the GHOST engine is.');
      }
      try {
        return { program: address(program), service: ShieldedAddress.fromBytes(unhex(service)), platform: ShieldedAddress.fromBytes(unhex(platform)) };
      } catch {
        throw new EngineUnavailable('BAD_CONFIG', 'This site did not say where the GHOST engine is.');
      }
    },
    async market(mint) {
      const o = await ask(`/market/${mintHex(mint)}`);
      if (o['shown'] !== true) return { shown: false, why: o['why'] === 'not_open' ? 'not_open' : 'no_such_market' };
      return { shown: true, slot: whole(o['slot']), phase: o['phase'] === 'pool' ? 'pool' : 'curve', valuation: whole(o['valuation']), progress: typeof o['progress'] === 'number' ? o['progress'] : 0 };
    },
    async quote(mint, side, amount) {
      const o = await ask(`/quote/${mintHex(mint)}?side=${side}&amount=${amount.toString()}`);
      if (o['quoted'] !== true) return { quoted: false, why: String(o['why'] ?? '') };
      return { quoted: true, out: whole(o['out']), fee: whole(o['fee']), price: whole(o['price']), change: whole(o['change']), graduates: o['graduates'] === true };
    },
    async opening(mint) {
      const o = await ask(`/opening/${mintHex(mint)}`);
      if (o['ready'] !== true) return { ready: false, why: String(o['why'] ?? '') };
      try {
        // Read as the service's own answer is read: an instruction is a program, its data and its accounts, or nothing.
        const read = readOpening({ said: 'OPENING', instructions: o['instructions'] });
        return read.ready ? { ready: true, instructions: read.instructions } : { ready: false, why: read.why };
      } catch {
        throw new EngineUnavailable('BAD_OPENING', 'This site handed on an opening that is no instruction.');
      }
    },
    async register(shielded) {
      const o = await ask('/register', { address: Array.from(shielded.toBytes(), (b) => b.toString(16).padStart(2, '0')).join('') });
      return o['registered'] === true;
    },
    async askForFees(mint) {
      const o = await ask('/claim', { market: mintHex(mint) });
      const said = o['claim'];
      if (said === 'queued' || said === 'asked_before' || said === 'no_such_ledger' || said === 'no_such_market') return said;
      throw new EngineUnavailable('BAD_ANSWER', 'This site did not say what came of the request.');
    },
  };
}
V62B_FILE_22
mkdir -p "$C/repo/shared/src/ghost-engine"
cat > "$C/repo/shared/src/ghost-engine/flows.ts" <<'V62B_FILE_23'
/**
 * What a wallet does at the GHOST engine, from beginning to end: a launch, a
 * purchase, a creator asking for her fees.
 *
 * Everything here is the public path: nothing needs a proof from the wallet.
 * A launch is three transactions its creator signs. The first makes the
 * token: its mint, its whole supply, and the shielded pool's own account for
 * it. The second creates the market and deposits the supply for it, both or
 * neither. The third opens the market: the service makes that instruction,
 * with its proof, and the creator sends it. A purchase is one transaction: a
 * public order, a deposit that carries its terms for the service alone.
 *
 * This file knows no browser and no server. A wallet, a ledger and this
 * site's routes are handed to it as what they can do (`EngineWallet`,
 * `EngineLedger`, `EngineSite`), so that a page and a test run the same
 * steps.
 *
 * What is not here, because it needs a proof of the pool from the wallet: an
 * order paid from shielded notes, and a sale. An order that was not filled
 * by its last slot needs nothing from its maker: the service pays it back
 * when it next has nothing else to do, and `paid` finds the note.
 */
import { type Address, type Instruction, type Transaction, isAddress } from '@solana/kit';
import { type Bytes32, type ShieldedAddress, type ViewingKey, type X25519PublicKey, bytes32 } from '@heliuslabs/spr/keypair';
import { type IndexedShieldedTransaction, SOL_MINT, type ShieldedKeys } from '@heliuslabs/spr/transaction';
import { type Lifetime, composeV1, priorityFeeFor } from '../tx.js';
import { drawBlinding, drawCreationNote, drawElement, drawMintSeed, drawNonce, drawSalt, drawViewTag } from './draw.js';
import { COMPUTE_UNITS, DEFAULT_MICRO_LAMPORTS_PER_UNIT, doorInstruction, marketCreationInstructions, publicOrderInstruction } from './instructions.js';
import { MINT_BYTES, POOL, anybodyMayAddATokenToThePool, launchMintInstructions, poolAccountAddress, poolAccountInstruction, poolConfigAddress, poolNumberAddress, readLaunchMint, readPoolNumber } from './mint.js';
import { type LedgerTransaction, type PaidNote, paidBack, readNotes, shieldedTransactions } from './notes.js';
import { type Fate, type KeptTerms, fatesOf } from './fate.js';
import { type DepositKey, type DepositKeys, type OrderTerms, marketAddress, orderHash, publicOrderNote } from './order.js';
import { FEE_TIERS_BPS, type FeeTierBps, type Side } from './profile.js';
import { type NoteExit, type NoteOrder, type NoteProofs, POOL_TREE, type Prove, assembleNoteOrder, noteExitInputs, noteExitInstruction, noteExitOutputs, noteOrderInputs, noteOrderInstruction, noteOrderOutputs, seal } from './spend.js';
import { type EngineConfig, type EngineSite, EngineUnavailable, type Estimate, type FeesAsked, type Opening } from './site.js';

/** A wallet, as the engine's flows need it. */
export interface EngineWallet {
  /** The Solana address that holds the lamports, signs and pays. */
  readonly address: Address;
  /** The shielded address of the same person: what an order buys is paid to it, and a creator's share of the fees. */
  readonly shielded: ShieldedAddress;
  /** Adds this wallet's signature to a transaction. */
  sign(transaction: Transaction): Promise<Transaction>;
  /** The keys of deposits, one for each 32 bytes of context, each derived from this wallet's viewing key. */
  depositKeys(contexts: readonly Uint8Array[]): Promise<DepositKeys>;
  /** What this wallet offers for a compute unit right now, in millionths of a lamport. Never less than the engine's runs offer. */
  priority?(): number;
  /**
   * What reads this wallet's notes: the key holder of the pool's SDK, which is asked to decrypt and to derive and
   * hands out no key. Absent for a wallet that can send and cannot read.
   */
  readonly keys?: ShieldedKeys;
  /**
   * This wallet's Ed25519 signature over bytes as they are: 64 bytes. A note's owner signs the digest of the
   * transaction that spends it; the signature goes into the proof of the pool and stands on no ledger. Absent
   * for a wallet that cannot sign a message.
   */
  signMessage?(message: Uint8Array): Promise<Uint8Array>;
  /**
   * Has the pool's proof made for a transaction that spends this wallet's notes: the wallet's key holder puts in
   * the secret its nullifiers are made of and asks the pool's prover. Whoever proves sees the notes that are
   * spent, what they become, and that secret; with it, every spend of this wallet can be told from then on.
   * Absent for a wallet that cannot spend.
   */
  prove?: Prove;
}

/** A ledger, as the engine's flows need it. */
export interface EngineLedger {
  /** A recent blockhash and the last block height it is good for. */
  lifetime(): Promise<Lifetime>;
  /** Sends a signed transaction and resolves with its signature once the node has taken it. Rejects where the node refuses it: nothing was sent then. */
  send(transaction: Transaction): Promise<string>;
  /** Sends the same signed transaction once more: a network may drop what it was sent once. */
  resend?(transaction: Transaction): Promise<void>;
  /** Where a transaction stands: `null` while the ledger has not confirmed it. */
  outcome(signature: string): Promise<{ readonly slot: bigint; readonly error: string | null } | null>;
  blockHeight(): Promise<bigint>;
  slot(): Promise<bigint>;
  /** The data of an account, or `null` where there is none. */
  account(address: Address): Promise<Uint8Array | null>;
  /** The lamports an address holds. */
  balance(address: Address): Promise<bigint>;
  /** What an account of so many bytes must hold to stay, in lamports. */
  rent(bytes: number): Promise<bigint>;
  /**
   * The newest confirmed transactions that name an address, newest first: at most `limit` of them, and only those
   * older than the transaction `before`, where one is named. A node hands out a few at a time.
   */
  history(address: Address, limit: number, before?: string): Promise<readonly { readonly signature: string; readonly slot: bigint; readonly failed: boolean }[]>;
  /** A confirmed transaction with every instruction it ran, or `null` where the ledger has none of that signature. */
  transaction(signature: string): Promise<LedgerTransaction | null>;
}

/** Why a flow stopped. */
export type FlowCode =
  | 'BAD_FORM'
  | 'NOT_ENOUGH_SOL'
  | 'NO_POOL'
  | 'POOL_CLOSED_TO_NEW_TOKENS'
  | 'NOT_THIS_CREATORS_MINT'
  | 'NOT_SENT'
  | 'FAILED'
  | 'EXPIRED'
  | 'NOT_QUOTED'
  | 'NOT_OPENED'
  | 'NO_KEYS'
  | 'NOT_READ'
  | 'NOT_REGISTERED'
  | 'NOT_PROVED';

/** A flow that stopped: at which step, why, and what the ledger or the site said, if anything. */
export class FlowError extends Error {
  constructor(readonly code: FlowCode, readonly step: string, message: string, readonly said = '') {
    super(message);
    this.name = 'FlowError';
  }
}

/** A transaction that the ledger confirmed, and that did not fail. */
export interface Landed {
  readonly signature: string;
  readonly slot: bigint;
}

/** How a flow waits. Tests replace it; nothing else should. */
export interface FlowClock {
  readonly sleep?: (ms: number) => Promise<void>;
  /** Milliseconds between two looks at the ledger. */
  readonly pollMs?: number;
}

const hex = (bytes: Uint8Array): string => Array.from(bytes, (b) => b.toString(16).padStart(2, '0')).join('');
const saidBy = (error: unknown): string => (error instanceof Error ? error.message : String(error)).slice(0, 600);
const RESEND_EVERY_MS = 2_000;

/** A wallet's keys, as far as deposits need them: every wallet of the pool's SDK has them, whatever it is made from. */
export interface ViewingKeys {
  /** Every viewing key held, the current one first. */
  viewingPublicKeys(): readonly X25519PublicKey[];
  transactionKeys(requests: readonly { readonly viewingPublicKey: X25519PublicKey; readonly firstNullifier: Bytes32 }[]): Promise<readonly ViewingKey[]>;
}

/**
 * `EngineWallet.depositKeys` for a wallet whose keys the pool's SDK holds: its
 * own wallet, or one derived from a wallet extension's signature. The keys are
 * asked for once, for every deposit a transaction will carry.
 */
export function derivedDepositKeys(keys: ViewingKeys): (contexts: readonly Uint8Array[]) => Promise<DepositKeys> {
  return async (contexts) => {
    const current = keys.viewingPublicKeys()[0];
    if (!current) throw new FlowError('NO_KEYS', 'keys', 'This wallet has no viewing key.');
    const made = await keys.transactionKeys(contexts.map((context) => ({ viewingPublicKey: current, firstNullifier: bytes32(context) })));
    const byContext = new Map<string, DepositKey>();
    contexts.forEach((context, i) => {
      const key = made[i];
      if (key) byContext.set(hex(context), key);
    });
    return {
      transactionViewingKey(context) {
        const key = byContext.get(hex(context));
        if (!key) throw new FlowError('NO_KEYS', 'keys', 'The key of a deposit was not derived before the deposit was built.');
        return key;
      },
    };
  };
}

/**
 * Signs a transaction of these instructions, sends it, and stays with it
 * until the ledger has confirmed it or it is too old to ever be confirmed.
 */
export async function land(wallet: EngineWallet, ledger: EngineLedger, step: string, instructions: readonly Instruction[], computeUnits: number, clock: FlowClock = {}): Promise<Landed> {
  const sleep = clock.sleep ?? ((ms: number) => new Promise<void>((resolve) => setTimeout(resolve, ms)));
  const pollMs = clock.pollMs ?? 400;
  const lifetime = await ledger.lifetime();
  const price = Math.max(wallet.priority?.() ?? 0, DEFAULT_MICRO_LAMPORTS_PER_UNIT);
  const signed = await wallet.sign(composeV1({ feePayer: wallet.address, lifetime, instructions, computeUnitLimit: computeUnits, priorityFeeLamports: priorityFeeFor(price, computeUnits) }));
  let signature: string;
  try {
    signature = await ledger.send(signed);
  } catch (error) {
    throw new FlowError('NOT_SENT', step, 'The ledger did not take the transaction. Nothing was sent.', saidBy(error));
  }
  let waited = 0;
  for (;;) {
    await sleep(pollMs);
    waited += pollMs;
    // A node that does not answer decides nothing either way.
    const outcome = await ledger.outcome(signature).catch(() => undefined);
    if (outcome) {
      if (outcome.error !== null) throw new FlowError('FAILED', step, 'The transaction failed on the ledger. It cost its fee and changed nothing else.', outcome.error);
      return { signature, slot: outcome.slot };
    }
    if (outcome === null) {
      const height = await ledger.blockHeight().catch(() => null);
      if (height !== null && height > lifetime.lastValidBlockHeight) {
        // Height first, outcome second: a transaction that made its last block is visible by the time it is asked for again.
        const last = await ledger.outcome(signature).catch(() => null);
        if (last && last.error === null) return { signature, slot: last.slot };
        if (last) throw new FlowError('FAILED', step, 'The transaction failed on the ledger. It cost its fee and changed nothing else.', last.error ?? '');
        throw new FlowError('EXPIRED', step, 'The transaction was not confirmed in time and can no longer be. Nothing was taken.');
      }
    }
    if (ledger.resend && waited >= RESEND_EVERY_MS) {
      waited = 0;
      await ledger.resend(signed).catch(() => undefined);
    }
  }
}

/* ------------------------------------------------------------------ */
/* A launch                                                            */
/* ------------------------------------------------------------------ */

/** What a creator fills in. */
export interface LaunchForm {
  /** 1 to 32 bytes of text. */
  readonly name: string;
  /** 1 to 10 capital letters and digits. */
  readonly symbol: string;
  /** Where the token's description is: up to 200 bytes. May be empty. */
  readonly link: string;
  /** The fee of the market, for good: 200, 300 or 400 hundredths of a percent. */
  readonly bps: FeeTierBps;
}

/** What is wrong with a launch form, as the GHOST program would refuse it, or `null`. */
export function launchFormProblem(form: LaunchForm): string | null {
  const bytes = (text: string): number => new TextEncoder().encode(text).length;
  const plain = (text: string): boolean => !/[\u0000-\u001f\u007f-\u009f]/.test(text);
  if (!(FEE_TIERS_BPS as readonly number[]).includes(form.bps)) return 'The fee is 2, 3 or 4 percent.';
  if (bytes(form.name) < 1 || bytes(form.name) > 32 || !plain(form.name)) return 'A name is 1 to 32 bytes of plain text.';
  if (!/^[A-Z0-9]{1,10}$/.test(form.symbol)) return 'A symbol is 1 to 10 capital letters and digits.';
  if (bytes(form.link) > 200 || !plain(form.link)) return 'A link is at most 200 bytes of plain text.';
  return null;
}

/** The bytes of the accounts a launch creates, besides the mint: two token accounts, the pool's entry for the token, the market. */
const LAUNCH_ACCOUNT_BYTES = [MINT_BYTES, 165, 165, 48, 1008] as const;
/** What the fees of a launch's three transactions and the pool's own fees come to at most, in lamports, at the engine's own price for a compute unit. */
const LAUNCH_FEES = 100_000n;

/** What a launch costs its creator in lamports: what the five accounts it creates must hold, and its fees. */
export async function launchCost(ledger: EngineLedger): Promise<bigint> {
  let total = LAUNCH_FEES;
  for (const bytes of LAUNCH_ACCOUNT_BYTES) total += await ledger.rent(bytes);
  return total;
}

/** The steps of a launch, in their order. */
export type LaunchStep = 'token' | 'market' | 'address' | 'opening';

export interface LaunchOptions extends FlowClock {
  /** Told when a step begins and when it is done, with the signature of its transaction if it has one. */
  readonly progress?: (step: LaunchStep, state: 'begun' | 'done', signature?: string) => void;
  /**
   * The mint of a launch that stopped after its first transaction: it is
   * taken up from there. It has to be this creator's and ready.
   */
  readonly mint?: Address;
  /** How long to wait before the service is asked for the opening again, in milliseconds: once for each further try. */
  readonly openingWaitsMs?: readonly number[];
}

/** A launch that got through. */
export interface Launched {
  readonly mint: Address;
  /** The market's account. */
  readonly market: Address;
  /** The transaction of each step. `token` is empty where the launch was taken up from a mint that was there. */
  readonly signatures: { readonly token: string; readonly market: string; readonly opening: string };
  /** Whether the service took the creator's shielded address. Where not, it is given again when she asks for her fees. */
  readonly registered: boolean;
}

/** How long to wait when this site says it was asked too often, in milliseconds. */
const ASKED_TOO_OFTEN_WAIT_MS = 20_000;

/**
 * Opens a market that is created and has its supply: asks this site for the
 * opening, which the service makes, and sends it as the creator. An opening
 * is good for a few slots only. One that came too late is asked for again.
 */
export async function openMarket(wallet: EngineWallet, ledger: EngineLedger, site: EngineSite, mint: Address, options: Pick<LaunchOptions, 'openingWaitsMs' | 'sleep' | 'pollMs'> = {}): Promise<Landed> {
  const sleep = options.sleep ?? ((ms: number) => new Promise<void>((resolve) => setTimeout(resolve, ms)));
  const waits = options.openingWaitsMs ?? [5_000, 10_000, 20_000];
  let why = '';
  for (let attempt = 0; ; attempt++) {
    let opening: Opening;
    try {
      opening = await site.opening(mint);
    } catch (error) {
      // This site lets each visitor ask for so many openings a minute: each is a proof the service makes. Asked too
      // often is no reason to give a launch up at its last step: wait, and ask again.
      if (!(error instanceof EngineUnavailable) || error.code !== 'RATE_LIMIT' || attempt >= waits.length) throw error;
      await sleep(ASKED_TOO_OFTEN_WAIT_MS);
      continue;
    }
    if (opening.ready) {
      const [first] = opening.instructions;
      if (!first || opening.instructions.length !== 1) throw new FlowError('NOT_OPENED', 'opening', 'The service handed out an opening in more than one instruction, which this page does not send.');
      try {
        return await land(wallet, ledger, 'opening', [doorInstruction(first, wallet.address)], COMPUTE_UNITS.opening, options);
      } catch (error) {
        // Too late for its slots, or the market moved on: the next opening is a new one. A node that took nothing ends the flow.
        if (!(error instanceof FlowError) || error.code === 'NOT_SENT' || attempt >= waits.length) throw error;
        why = error.said || error.message;
      }
    } else {
      if (opening.why === 'the_market_is_open') throw new FlowError('NOT_OPENED', 'opening', 'This market is open already.', opening.why);
      why = opening.why;
      if (attempt >= waits.length) throw new FlowError('NOT_OPENED', 'opening', 'The service has no opening for this market yet. It can be asked again later: nothing is lost.', why);
    }
    await sleep(waits[attempt] ?? 0);
  }
}

/**
 * A launch, from nothing: the token, the market with its supply, the
 * creator's address for her fees, the opening. Three transactions, each
 * signed by the creator alone. Throws a `FlowError` that names the step it
 * stopped at. A launch that stopped after its token can be taken up again
 * with `options.mint`; one that stopped before its opening is opened with
 * `openMarket`.
 */
export async function launch(wallet: EngineWallet, ledger: EngineLedger, site: EngineSite, config: EngineConfig, form: LaunchForm, options: LaunchOptions = {}): Promise<Launched> {
  const problem = launchFormProblem(form);
  if (problem) throw new FlowError('BAD_FORM', 'token', problem);
  const tell = options.progress ?? (() => undefined);
  let mint = options.mint;
  let token = '';

  tell('token', 'begun');
  if (mint) {
    const data = await ledger.account(mint);
    const read = data ? readLaunchMint(data) : null;
    if (!read || !read.ready || read.authority !== wallet.address) throw new FlowError('NOT_THIS_CREATORS_MINT', 'token', 'That mint is not one this wallet can create a market for.', read && !read.ready ? read.why : '');
    if (!(await ledger.account(await poolAccountAddress(mint)))) token = (await land(wallet, ledger, 'token', [await poolAccountInstruction(wallet.address, mint)], COMPUTE_UNITS.poolAccount, options)).signature;
  } else {
    // Before anything is sent: a token the pool will not take cannot be launched, and its mint would be left over.
    const poolConfig = await ledger.account(await poolConfigAddress());
    if (!poolConfig) throw new FlowError('NO_POOL', 'token', 'The shielded pool was not found on this ledger.');
    if (!anybodyMayAddATokenToThePool(poolConfig)) throw new FlowError('POOL_CLOSED_TO_NEW_TOKENS', 'token', 'The shielded pool does not let just anybody add a token right now. A new token cannot be launched until it does.');
    const cost = await launchCost(ledger);
    if ((await ledger.balance(wallet.address)) < cost) throw new FlowError('NOT_ENOUGH_SOL', 'token', `A launch costs about ${cost} lamports, most of it what the accounts it creates must hold. This wallet holds less.`);
    const made = await launchMintInstructions(wallet.address, drawMintSeed(), await ledger.rent(MINT_BYTES));
    mint = made.mint;
    token = (await land(wallet, ledger, 'token', [...made.instructions, await poolAccountInstruction(wallet.address, mint)], COMPUTE_UNITS.mint + COMPUTE_UNITS.poolAccount, options)).signature;
  }
  tell('token', 'done', token || undefined);

  tell('market', 'begun');
  const notes = [drawCreationNote(), drawCreationNote()] as const;
  const keys = await wallet.depositKeys(notes.map((note) => note.context));
  const creation = await marketCreationInstructions(
    config.program,
    wallet.address,
    { transactionViewingKey: (context) => keys.transactionViewingKey(context), shieldedAddress: () => wallet.shielded },
    { mint, bps: form.bps, name: form.name, symbol: form.symbol, link: form.link, serviceViewingKey: config.service.viewingPublicKey.toBytes(), platformOwnerHash: config.platform.ownerHash(), notes },
  );
  // Both or neither: a market whose supply did not arrive could never be opened, and its mint could make no other.
  const market = await land(wallet, ledger, 'market', [creation.create, creation.deposit], COMPUTE_UNITS.createMarket + COMPUTE_UNITS.deposit, options);
  tell('market', 'done', market.signature);

  tell('address', 'begun');
  // The service pays a creator's share only to an address it has been told. A launch does not fail for it.
  const registered = await site.register(wallet.shielded).catch(() => false);
  tell('address', 'done');

  tell('opening', 'begun');
  const opening = await openMarket(wallet, ledger, site, mint, options);
  tell('opening', 'done', opening.signature);
  return { mint, market: creation.market.account, signatures: { token, market: market.signature, opening: opening.signature }, registered };
}

/* ------------------------------------------------------------------ */
/* A purchase                                                          */
/* ------------------------------------------------------------------ */

/**
 * The limit of an order, from the price of an estimate and how far the
 * order may be filled from it, in hundredths of a percent. An order is
 * filled at the market's true price or not at all, so a limit above the
 * estimate costs nothing by itself: it says how far the market may have
 * moved, and how far what is shown may be from the market as it is. What is
 * shown is rounded down, so a limit that is the estimate itself is often
 * not filled.
 */
export function limitWithTolerance(side: Side, price: bigint, toleranceBps: number): bigint {
  if (!Number.isInteger(toleranceBps) || toleranceBps < 0 || toleranceBps > 5_000) throw new RangeError('a tolerance is 0 to 50 percent, in hundredths of a percent');
  if (price <= 0n) throw new RangeError('a price is an amount');
  const part = BigInt(toleranceBps);
  return side === 'buy' ? price + (price * part + 9_999n) / 10_000n : price - (price * part) / 10_000n;
}

export interface BuyOptions extends FlowClock {
  /** How far the fill may be from the estimate, in hundredths of a percent. */
  readonly toleranceBps: number;
  /** For how many slots the order may be filled. After its last slot it can only be paid back. */
  readonly goodForSlots: bigint;
}

/** A public order that is on the ledger. */
export interface Bought extends Landed {
  /** What the order's note commits to. Its maker keeps it: with it the order is found again. */
  readonly orderHash: Uint8Array;
  readonly terms: OrderTerms;
  readonly lamports: bigint;
  /** The blinding of the order's note. Its maker keeps it: it is needed to have the order paid back. */
  readonly blinding: Uint8Array;
  /** The commitment of the order's note. With the terms, its maker learns from it what became of the order (`whatBecame`). */
  readonly orderNote: Uint8Array;
  /** What this site said the order would get when it was made. */
  readonly estimate: Extract<Estimate, { quoted: true }>;
}

/** What a public order costs besides what it holds: the pool's fee for a deposit and the fee of its transaction, at most. */
const ORDER_FEES = 20_000n;

/**
 * A purchase: asks this site what the lamports would get, makes a public
 * order whose limit is that estimate and a tolerance, and sends it. The
 * service fills it at the market's true price if that is within the limit;
 * what it buys is paid to the wallet's shielded address. An order that is not
 * filled by its last slot is paid back to that address by the service, whole,
 * when the service next has nothing else to do: `paid` finds the note. Until
 * then the lamports are in a note of the market's address. While the order is
 * good, the engine's program lets them go nowhere but into a fill within the
 * order's limit; after its last slot, nowhere but back.
 */
export async function buy(wallet: EngineWallet, ledger: EngineLedger, site: EngineSite, config: EngineConfig, mint: Address, lamports: bigint, options: BuyOptions): Promise<Bought> {
  if (options.goodForSlots <= 0n || options.goodForSlots > 1_000_000n) throw new FlowError('BAD_FORM', 'order', 'An order is good for a number of slots.');
  const estimate = await site.quote(mint, 'buy', lamports);
  if (!estimate.quoted) throw new FlowError('NOT_QUOTED', 'order', 'No order of this size can be filled at this market right now.', estimate.why);
  if ((await ledger.balance(wallet.address)) < lamports + ORDER_FEES) throw new FlowError('NOT_ENOUGH_SOL', 'order', 'This wallet does not hold what the order holds and its fees.');
  const terms: OrderTerms = { side: 'buy', limit: limitWithTolerance('buy', estimate.price, options.toleranceBps), lastSlot: (await ledger.slot()) + options.goodForSlots, nonce: drawNonce(), pay: wallet.shielded };
  const commitment = orderHash(terms);
  const blinding = drawBlinding();
  const market = await marketAddress(config.program, mint, config.service.viewingPublicKey.toBytes());
  const order = await publicOrderInstruction(config.program, wallet.address, await wallet.depositKeys([commitment]), {
    market,
    terms,
    lamports,
    blinding,
    salt: drawSalt(),
    viewTag: drawViewTag(),
  });
  const landed = await land(wallet, ledger, 'order', [order.instruction], COMPUTE_UNITS.deposit, options);
  return { ...landed, orderHash: order.built.orderHash, terms, lamports, blinding, orderNote: publicOrderNote(config.program, { market, terms, lamports, blinding }), estimate };
}

/* ------------------------------------------------------------------ */
/* A sale                                                              */
/* ------------------------------------------------------------------ */

/** What a wallet takes from outside to spend a note: see `spend.ts`. The proof it has made itself. */
export interface SpendMeans {
  /** Where the note is in the pool's tree, and that its nullifier is in no tree: from the pool's indexer. */
  readonly proofs: NoteProofs;
}

export interface SellOptions extends BuyOptions {
  /** For how long the pool takes the transaction, in seconds from now. Ten minutes where nothing is said. */
  readonly takenForSeconds?: number;
}

/** An order made of a note that is on the ledger. */
export interface Sold extends Landed {
  readonly orderHash: Uint8Array;
  readonly terms: OrderTerms;
  /** How much of the note the order holds, in base units of the token. */
  readonly amount: bigint;
  /** What the rest of the note is: it came back to the wallet as a note of its own, in this same transaction. */
  readonly rest: bigint;
  /**
   * The 32 bytes that were drawn for this transaction. With the note that was spent they make the order's note
   * and the rest again: paying the order back needs the order's note, as it needs a purchase's blinding.
   */
  readonly seed: Uint8Array;
  /** The commitment of the order's note. With the terms, its maker learns from it what became of the order (`whatBecame`). */
  readonly orderNote: Uint8Array;
  /** What this site said the order would get when it was made. */
  readonly estimate: Extract<Estimate, { quoted: true }>;
}

/**
 * A sale: an order made of a note of the market's token that the wallet
 * holds, for some of the note or all of it. This site is asked what the
 * tokens would get; the order's limit is that estimate less a tolerance. The
 * wallet states the transaction, signs its digest, has it proved by the
 * pool's prover, and sends it through the engine's door for a wallet's own
 * notes. The service fills
 * the order at the market's true price if that is at least the limit, and
 * pays the SOL to the wallet's shielded address; the rest of the note is the
 * wallet's again at once. An order that is not filled by its last slot is
 * paid back as a purchase is.
 *
 * An order made of a note names nobody on the ledger, not even to the
 * service: the service reads the orders of the addresses it was told and no
 * other. So it is told the wallet's shielded address first, as a creator's
 * is; an order it cannot read is never filled and never paid back by it.
 *
 * The transaction does not name the market's account. To find the rest and
 * to see the note as spent, `paid` is told the signature this returns.
 */
export async function sell(wallet: EngineWallet, ledger: EngineLedger, site: EngineSite, config: EngineConfig, mint: Address, note: PaidNote, amount: bigint, options: SellOptions, means: SpendMeans): Promise<Sold> {
  if (options.goodForSlots <= 0n || options.goodForSlots > 1_000_000n) throw new FlowError('BAD_FORM', 'order', 'An order is good for a number of slots.');
  if (!wallet.keys || !wallet.signMessage || !wallet.prove) throw new FlowError('NO_KEYS', 'order', 'This wallet cannot spend a note: it holds no keys of the pool, cannot sign a message, or cannot have a proof made.');
  if (note.asset !== mint || note.ring !== config.program) throw new FlowError('BAD_FORM', 'order', 'A sale is made of a note of the market\'s own token in the engine\'s ring.');
  if (note.spent) throw new FlowError('BAD_FORM', 'order', 'This note was spent.');
  if (amount <= 0n || amount > note.amount) throw new FlowError('BAD_FORM', 'order', 'A sale is of some of the note, or of all of it.');
  const taken = options.takenForSeconds ?? 600;
  if (!Number.isInteger(taken) || taken < 30 || taken > 86_400) throw new FlowError('BAD_FORM', 'order', 'The pool takes a transaction for thirty seconds to a day.');
  const estimate = await site.quote(mint, 'sell', amount);
  if (!estimate.quoted) throw new FlowError('NOT_QUOTED', 'order', 'No order of this size can be filled at this market right now.', estimate.why);
  if ((await ledger.balance(wallet.address)) < ORDER_FEES) throw new FlowError('NOT_ENOUGH_SOL', 'order', 'This wallet does not hold the fees of the transaction.');
  if (!(await site.register(wallet.shielded))) throw new FlowError('NOT_REGISTERED', 'order', 'The service did not take this wallet\'s shielded address: it could not read the order.');
  // The pool's number for the token: the notes the order makes name their token by it.
  const record = await ledger.account(await poolNumberAddress(mint));
  const number = record === null ? null : readPoolNumber(record, mint);
  if (number === null) throw new FlowError('NO_POOL', 'order', 'The shielded pool has not taken this token in.');
  const terms: OrderTerms = { side: 'sell', limit: limitWithTolerance('sell', estimate.price, options.toleranceBps), lastSlot: (await ledger.slot()) + options.goodForSlots, nonce: drawNonce(), pay: wallet.shielded };
  const order: NoteOrder = {
    program: config.program,
    payer: wallet.address,
    spent: note.input,
    number,
    maker: wallet.shielded,
    market: await marketAddress(config.program, mint, config.service.viewingPublicKey.toBytes()),
    terms,
    amount,
    seed: drawElement(),
    tags: [drawViewTag(), drawViewTag()],
    expiryUnixTs: BigInt(Math.floor(Date.now() / 1000) + taken),
  };
  const outputs = noteOrderOutputs(order);
  const first = note.input.nullifier();
  // The key of this transaction: the wallet's key holder derives it and hands it out for this one sealing.
  const [tx] = await wallet.keys.transactionKeys([{ viewingPublicKey: wallet.shielded.viewingPublicKey, firstNullifier: first }]);
  if (tx === undefined) throw new FlowError('NO_KEYS', 'order', 'This wallet did not hand out the key of the transaction.');
  let inputs;
  try {
    inputs = noteOrderInputs(order, outputs, seal(tx, outputs.made));
  } finally {
    tx.destroy();
  }
  let instruction: Instruction;
  try {
    const where = await means.proofs({ hash: note.input.hash(), nullifier: first, leaf: note.leaf });
    const sign = wallet.signMessage.bind(wallet);
    const prove = wallet.prove.bind(wallet);
    const assembled = await assembleNoteOrder(inputs, config.program, { signingPublicKey: wallet.shielded.signingPublicKey, sign }, where);
    instruction = await noteOrderInstruction(config.program, wallet.address, assembled, await prove(assembled));
  } catch (error) {
    throw new FlowError('NOT_PROVED', 'order', 'The transaction of the pool could not be stated and proved.', saidBy(error));
  }
  const landed = await land(wallet, ledger, 'order', [instruction], COMPUTE_UNITS.ownNotes, options);
  return { ...landed, orderHash: orderHash(terms), terms, amount, rest: note.amount - amount, seed: order.seed, orderNote: orderNoteOf(outputs), estimate };
}

/** The commitment of the note an order of a note makes for the market: the first of the notes it makes. */
function orderNoteOf(outputs: ReturnType<typeof noteOrderOutputs>): Uint8Array {
  const first = outputs.made[0];
  if (first === undefined) throw new FlowError('BAD_FORM', 'order', 'An order makes a note for the market.');
  return first.hash(POOL_TREE);
}

/* ------------------------------------------------------------------ */
/* A purchase from inside the pool                                     */
/* ------------------------------------------------------------------ */

/** An order to buy, made of a note of SOL that is on the ledger. */
export interface BoughtWithNote extends Landed {
  readonly orderHash: Uint8Array;
  readonly terms: OrderTerms;
  /** How many lamports of the note the order holds. */
  readonly lamports: bigint;
  /** What the rest of the note is: it came back to the wallet as a note of its own, in this same transaction. */
  readonly rest: bigint;
  /** The 32 bytes that were drawn for this transaction: with the note that was spent they make the order's note and the rest again. */
  readonly seed: Uint8Array;
  /** The commitment of the order's note. With the terms, its maker learns from it what became of the order (`whatBecame`). */
  readonly orderNote: Uint8Array;
  /** What this site said the order would get when it was made. */
  readonly estimate: Extract<Estimate, { quoted: true }>;
}

/**
 * A purchase from inside the pool: an order to buy, made of a note of SOL
 * the wallet holds in the engine's ring. What a sale brought, a creator's
 * fees or an order that came back buys again without a lamport of it
 * leaving the pool: the order's note is the market's, the rest of the note
 * is the wallet's again at once, and what the order buys is paid to the
 * wallet's shielded address when the service fills it. No amount of it
 * stands on the ledger. What does is that this wallet paid for a
 * transaction of the engine's ring, and when.
 *
 * As for a sale, the service is told the wallet's shielded address first: an
 * order made of a note names nobody on the ledger, and the service reads the
 * orders of the addresses it was told. And as for a sale, `paid` is told the
 * signature this returns to see the note as spent and to find the rest.
 */
export async function buyWithNote(wallet: EngineWallet, ledger: EngineLedger, site: EngineSite, config: EngineConfig, mint: Address, note: PaidNote, lamports: bigint, options: SellOptions, means: SpendMeans): Promise<BoughtWithNote> {
  if (options.goodForSlots <= 0n || options.goodForSlots > 1_000_000n) throw new FlowError('BAD_FORM', 'order', 'An order is good for a number of slots.');
  if (!wallet.keys || !wallet.signMessage || !wallet.prove) throw new FlowError('NO_KEYS', 'order', 'This wallet cannot spend a note: it holds no keys of the pool, cannot sign a message, or cannot have a proof made.');
  if (String(note.asset) !== String(SOL_MINT) || note.ring !== config.program) throw new FlowError('BAD_FORM', 'order', 'A purchase from inside the pool is made of a note of SOL in the engine\'s ring.');
  if (note.spent) throw new FlowError('BAD_FORM', 'order', 'This note was spent.');
  if (lamports <= 0n || lamports > note.amount) throw new FlowError('BAD_FORM', 'order', 'A purchase is made of some of the note, or of all of it.');
  const taken = options.takenForSeconds ?? 600;
  if (!Number.isInteger(taken) || taken < 30 || taken > 86_400) throw new FlowError('BAD_FORM', 'order', 'The pool takes a transaction for thirty seconds to a day.');
  const estimate = await site.quote(mint, 'buy', lamports);
  if (!estimate.quoted) throw new FlowError('NOT_QUOTED', 'order', 'No order of this size can be filled at this market right now.', estimate.why);
  if ((await ledger.balance(wallet.address)) < ORDER_FEES) throw new FlowError('NOT_ENOUGH_SOL', 'order', 'This wallet does not hold the fees of the transaction.');
  if (!(await site.register(wallet.shielded))) throw new FlowError('NOT_REGISTERED', 'order', 'The service did not take this wallet\'s shielded address: it could not read the order.');
  const terms: OrderTerms = { side: 'buy', limit: limitWithTolerance('buy', estimate.price, options.toleranceBps), lastSlot: (await ledger.slot()) + options.goodForSlots, nonce: drawNonce(), pay: wallet.shielded };
  const made: NoteOrder = {
    program: config.program,
    payer: wallet.address,
    spent: note.input,
    maker: wallet.shielded,
    market: await marketAddress(config.program, mint, config.service.viewingPublicKey.toBytes()),
    terms,
    amount: lamports,
    seed: drawElement(),
    tags: [drawViewTag(), drawViewTag()],
    expiryUnixTs: BigInt(Math.floor(Date.now() / 1000) + taken),
  };
  const outputs = noteOrderOutputs(made);
  const first = note.input.nullifier();
  const [tx] = await wallet.keys.transactionKeys([{ viewingPublicKey: wallet.shielded.viewingPublicKey, firstNullifier: first }]);
  if (tx === undefined) throw new FlowError('NO_KEYS', 'order', 'This wallet did not hand out the key of the transaction.');
  let inputs;
  try {
    inputs = noteOrderInputs(made, outputs, seal(tx, outputs.made));
  } finally {
    tx.destroy();
  }
  let instruction: Instruction;
  try {
    const place = await means.proofs({ hash: note.input.hash(), nullifier: first, leaf: note.leaf });
    const assembled = await assembleNoteOrder(inputs, config.program, { signingPublicKey: wallet.shielded.signingPublicKey, sign: wallet.signMessage.bind(wallet) }, place);
    instruction = await noteOrderInstruction(config.program, wallet.address, assembled, await wallet.prove(assembled));
  } catch (error) {
    throw new FlowError('NOT_PROVED', 'order', 'The transaction of the pool could not be stated and proved.', saidBy(error));
  }
  const landed = await land(wallet, ledger, 'order', [instruction], COMPUTE_UNITS.ownNotes, options);
  return { ...landed, orderHash: orderHash(terms), terms, lamports, rest: note.amount - lamports, seed: made.seed, orderNote: orderNoteOf(outputs), estimate };
}

/* ------------------------------------------------------------------ */
/* Lamports out of the pool                                            */
/* ------------------------------------------------------------------ */

/** How lamports are taken out. */
export interface TakeOutOptions extends FlowClock {
  /** How long the pool takes the transaction, in seconds from now. Ten minutes, where it is not said. */
  readonly takenForSeconds?: number;
}

/** Lamports that left the pool. */
export interface TakenOut extends Landed {
  /** The lamports that left, and the address on the ledger that got them. */
  readonly lamports: bigint;
  readonly to: Address;
  /** What the rest of the note is: it came back to the wallet as a note of its own, in this same transaction. */
  readonly rest: bigint;
  /** The 32 bytes that were drawn for this transaction: with the note that was spent they make the rest again. */
  readonly seed: Uint8Array;
}

/**
 * Lamports out of the pool: a note of SOL that the wallet holds in the
 * engine's ring -- what a sale brought, a creator's fees, an order that was
 * paid back -- is spent, some of it or all goes to an address on the ledger,
 * and the rest is the wallet's again as a note. The wallet states the
 * transaction, signs its digest, has it proved by the pool's prover, and
 * sends it through the engine's door for a wallet's own notes. Nobody else
 * has a part in it: no market, and not the service.
 *
 * The ledger shows the address and the amount to anybody. Whoever watches
 * can tell that this wallet's transaction took that much out of the pool,
 * not which note it was or where that note came from.
 *
 * To find the rest and to see the note as spent, `paid` is told the
 * signature this returns.
 */
export async function takeOut(wallet: EngineWallet, ledger: EngineLedger, config: EngineConfig, note: PaidNote, lamports: bigint, to: Address, options: TakeOutOptions, means: SpendMeans): Promise<TakenOut> {
  if (!wallet.keys || !wallet.signMessage || !wallet.prove) throw new FlowError('NO_KEYS', 'exit', 'This wallet cannot spend a note: it holds no keys of the pool, cannot sign a message, or cannot have a proof made.');
  if (String(note.asset) !== String(SOL_MINT) || note.ring !== config.program) throw new FlowError('BAD_FORM', 'exit', 'What is taken out here is a note of SOL in the engine\'s ring.');
  if (note.spent) throw new FlowError('BAD_FORM', 'exit', 'This note was spent.');
  if (lamports <= 0n || lamports > note.amount) throw new FlowError('BAD_FORM', 'exit', 'Some of the note is taken out, or all of it.');
  if (!isAddress(to)) throw new FlowError('BAD_FORM', 'exit', 'The lamports go to an address of the ledger.');
  const taken = options.takenForSeconds ?? 600;
  if (!Number.isInteger(taken) || taken < 30 || taken > 86_400) throw new FlowError('BAD_FORM', 'exit', 'The pool takes a transaction for thirty seconds to a day.');
  // An address that holds nothing must get what the ledger wants an account to hold: it takes no smaller transfer.
  if (to !== wallet.address) {
    const [holds, least] = await Promise.all([ledger.balance(to), ledger.rent(0)]);
    if (holds === 0n && lamports < least) throw new FlowError('BAD_FORM', 'exit', `An address that holds nothing has to get at least ${least} lamports.`);
  }
  if ((await ledger.balance(wallet.address)) < ORDER_FEES) throw new FlowError('NOT_ENOUGH_SOL', 'exit', 'This wallet does not hold the fees of the transaction.');
  const exit: NoteExit = {
    program: config.program,
    payer: wallet.address,
    spent: note.input,
    owner: wallet.shielded,
    to,
    lamports,
    seed: drawElement(),
    tag: drawViewTag(),
    expiryUnixTs: BigInt(Math.floor(Date.now() / 1000) + taken),
  };
  const outputs = noteExitOutputs(exit);
  const first = note.input.nullifier();
  const [tx] = await wallet.keys.transactionKeys([{ viewingPublicKey: wallet.shielded.viewingPublicKey, firstNullifier: first }]);
  if (tx === undefined) throw new FlowError('NO_KEYS', 'exit', 'This wallet did not hand out the key of the transaction.');
  let inputs;
  try {
    inputs = noteExitInputs(exit, outputs, seal(tx, outputs.made));
  } finally {
    tx.destroy();
  }
  let instruction: Instruction;
  try {
    const where = await means.proofs({ hash: note.input.hash(), nullifier: first, leaf: note.leaf });
    const sign = wallet.signMessage.bind(wallet);
    const prove = wallet.prove.bind(wallet);
    const assembled = await assembleNoteOrder(inputs, config.program, { signingPublicKey: wallet.shielded.signingPublicKey, sign }, where);
    instruction = await noteExitInstruction(config.program, wallet.address, assembled, await prove(assembled), to);
  } catch (error) {
    throw new FlowError('NOT_PROVED', 'exit', 'The transaction of the pool could not be stated and proved.', saidBy(error));
  }
  const landed = await land(wallet, ledger, 'exit', [instruction], COMPUTE_UNITS.exit, options);
  return { ...landed, lamports, to, rest: note.amount - lamports, seed: exit.seed };
}

/* ------------------------------------------------------------------ */
/* A creator's fees                                                    */
/* ------------------------------------------------------------------ */

/**
 * A creator asks for her share of the fees: the service is told her shielded
 * address, which it pays to and to no other, and that the fees be paid out.
 * It pays them in a transaction of its own, when it next works.
 */
export async function askForFees(wallet: Pick<EngineWallet, 'shielded'>, site: EngineSite, mint: Address): Promise<{ readonly registered: boolean; readonly asked: FeesAsked }> {
  const registered = await site.register(wallet.shielded);
  return { registered, asked: await site.askForFees(mint) };
}

/* ------------------------------------------------------------------ */
/* What became of an order                                             */
/* ------------------------------------------------------------------ */

export type { Fate, KeptTerms } from './fate.js';

export interface BecameOptions {
  /** The slot to read back to: for the oldest of the orders, the slot it landed in. Nothing paid an order before that. */
  readonly sinceSlot?: bigint;
  /** How many pages of the market's history are read at most, `HISTORY_PAGE` transactions each. 5 by default. */
  readonly pages?: number;
}

/** What became of some orders of one market. */
export interface Became {
  /** One for each order, in the order they were named. */
  readonly fates: readonly Fate[];
  /** How many transactions of the market were read. */
  readonly transactions: number;
  /** The reading stopped at its number of pages: an order that reads as not paid may have been paid before that. */
  readonly more: boolean;
}

/**
 * What became of orders a wallet made at one market: filled, paid back, or
 * neither yet. The market's history is read as `paid` reads it, and each
 * order is looked for by the tags the service publishes what it pays that
 * order under (`fate.ts`). Nothing is opened, so no key is needed, and the
 * service is not asked. The node that is asked learns that somebody reads
 * this market's transactions, as anybody may.
 */
export async function whatBecame(ledger: EngineLedger, config: EngineConfig, mint: Address, orders: readonly KeptTerms[], options: BecameOptions = {}): Promise<Became> {
  const pages = options.pages ?? 5;
  if (!Number.isInteger(pages) || pages < 1 || pages > 100) throw new FlowError('BAD_FORM', 'fates', 'A history is read a number of pages at a time.');
  const since = options.sinceSlot ?? 0n;
  const market = await marketAddress(config.program, mint, config.service.viewingPublicKey.toBytes());
  const listed: string[] = [];
  let before: string | undefined;
  let more = false;
  for (let page = 0; ; page++) {
    if (page === pages) {
      more = true;
      break;
    }
    const entries = await ledger.history(market.account, HISTORY_PAGE, before);
    const within = entries.filter((entry) => entry.slot >= since);
    for (const entry of within) if (!entry.failed) listed.push(entry.signature);
    const last = entries[entries.length - 1];
    if (last === undefined || entries.length < HISTORY_PAGE || within.length < entries.length) break;
    before = last.signature;
  }
  // The oldest first: the transaction that paid an order is the oldest one that carries a tag of it.
  const read: LedgerTransaction[] = [];
  for (const signature of listed.reverse()) {
    const transaction = await ledger.transaction(signature);
    if (transaction === null) throw new FlowError('NOT_READ', 'fates', 'The ledger did not hand out a transaction of the market that it listed.', signature);
    read.push(transaction);
  }
  return { fates: await fatesOf(orders, read, config.program, POOL, await ledger.slot()), transactions: read.length, more };
}

/* ------------------------------------------------------------------ */
/* What a wallet was paid                                              */
/* ------------------------------------------------------------------ */

/** How many transactions of a market's history are asked for at a time: what this site's relay hands out in one answer. */
export const HISTORY_PAGE = 10;

export interface PaidOptions {
  /**
   * The slot to read back to: transactions that landed before it are not read. For an order, the slot it landed
   * in: nothing paid it before that. 0 reads back to the market's creation.
   */
  readonly sinceSlot?: bigint;
  /** How many pages of the market's history are read at most, `HISTORY_PAGE` transactions each. 5 by default. */
  readonly pages?: number;
  /**
   * Transactions of the wallet's own in the engine's ring, by signature: they are read too, in whatever order
   * they are named. An order made of a note does not name the market's account, so the market's history does
   * not hold it; what it spent and what it gave back are found only where the wallet says which transaction it
   * was.
   */
  readonly own?: readonly string[];
}

/** A note a market paid a wallet. */
export interface MarketNote extends PaidNote {
  /** It is an order paid back: the transaction that made it went through the engine's refund door. */
  readonly paidBack: boolean;
}

/** What a wallet found of what a market paid it. */
export interface Paid {
  /** Its notes, in the order the pool's tree has them: what an order bought, change, an order paid back, a creator's fees. */
  readonly notes: readonly MarketNote[];
  /** What the unspent ones add up to: base units of the market's token, and lamports. A market pays in nothing else. */
  readonly tokens: bigint;
  readonly lamports: bigint;
  /** The pool's number for the market's token. */
  readonly number: bigint;
  /** How many transactions were read, the market's and the wallet's own, and how many outputs of them were tried. */
  readonly transactions: number;
  readonly tried: number;
  /** The reading stopped at its number of pages: older transactions of the market, if there are any, were not read. */
  readonly more: boolean;
}

/**
 * What a market paid a wallet: the notes the wallet's own viewing key opens
 * among the outputs of the market's transactions, read from the ledger and
 * held against it by the pool's SDK (`notes.ts`). Every delivery of the
 * service writes to the market's account, so the market's history is where
 * its payments are; an order itself does not name that account.
 *
 * The service is not asked and learns nothing from this. The node that is
 * asked learns that somebody reads this market's transactions, as anybody
 * may, and not which outputs opened.
 */
export async function paid(wallet: Pick<EngineWallet, 'keys'>, ledger: EngineLedger, config: EngineConfig, mint: Address, options: PaidOptions = {}): Promise<Paid> {
  if (!wallet.keys) throw new FlowError('NO_KEYS', 'notes', 'This wallet cannot read notes: it holds no keys of the pool.');
  const pages = options.pages ?? 5;
  if (!Number.isInteger(pages) || pages < 1 || pages > 100) throw new FlowError('BAD_FORM', 'notes', 'A history is read a number of pages at a time.');
  const since = options.sinceSlot ?? 0n;
  // The pool's number for the token: a note names its token by it, and the pool's SDK resolves it through this.
  const record = await ledger.account(await poolNumberAddress(mint));
  const number = record === null ? null : readPoolNumber(record, mint);
  if (number === null) throw new FlowError('NO_POOL', 'notes', 'The shielded pool has not taken this token in.');
  const market = await marketAddress(config.program, mint, config.service.viewingPublicKey.toBytes());
  const signatures: string[] = [];
  let before: string | undefined;
  let more = false;
  for (let page = 0; ; page++) {
    if (page === pages) {
      more = true;
      break;
    }
    const entries = await ledger.history(market.account, HISTORY_PAGE, before);
    const within = entries.filter((entry) => entry.slot >= since);
    for (const entry of within) if (!entry.failed) signatures.push(entry.signature);
    const last = entries[entries.length - 1];
    if (last === undefined || entries.length < HISTORY_PAGE || within.length < entries.length) break;
    before = last.signature;
  }
  // Oldest first, as the ledger has them: a note is spent by a transaction after the one that made it.
  const taken: LedgerTransaction[] = [];
  for (const signature of signatures.reverse()) {
    const transaction = await ledger.transaction(signature);
    if (transaction === null) throw new FlowError('NOT_READ', 'notes', 'The ledger did not hand out a transaction of the market that it listed.', signature);
    taken.push(transaction);
  }
  // The wallet's own transactions, after the market's. Their order does not matter to what is found: the pool's
  // SDK finds a note spent whichever it is given first, the transaction that made it or the one that spent it.
  const listed = new Set(signatures);
  for (const signature of options.own ?? []) {
    if (listed.has(signature)) continue;
    const transaction = await ledger.transaction(signature);
    if (transaction === null) throw new FlowError('NOT_READ', 'notes', 'The ledger does not have a transaction this wallet says it sent.', signature);
    if (transaction.failed || transaction.slot < since) continue;
    listed.add(signature);
    taken.push(transaction);
  }
  const read: IndexedShieldedTransaction[] = [];
  const refunds = new Set<string>();
  for (const transaction of taken) {
    read.push(...shieldedTransactions(transaction, POOL));
    if (paidBack(transaction, config.program)) refunds.add(transaction.signature);
  }
  const found = await readNotes(wallet.keys, read, [[number, mint]]);
  const notes: MarketNote[] = found.notes.map((note) => ({ ...note, paidBack: refunds.has(note.signature) }));
  const unspent = notes.filter((note) => !note.spent);
  const sum = (some: readonly PaidNote[]): bigint => some.reduce((total, note) => total + note.amount, 0n);
  return {
    notes,
    tokens: sum(unspent.filter((note) => note.asset === mint)),
    lamports: sum(unspent.filter((note) => note.asset === SOL_MINT)),
    number,
    transactions: taken.length,
    tried: found.tried,
    more,
  };
}
V62B_FILE_23
mkdir -p "$C/repo/web/src"
cat > "$C/repo/web/src/ghost-engine-wallet.ts" <<'V62B_FILE_24'
/**
 * The wallet and the ledger of a page, as the GHOST engine's flows take them.
 *
 * The flows know no browser (`shared/src/ghost-engine/flows.ts`). This file
 * hands them the wallet that is unlocked in this tab, whichever kind it is,
 * and the ledger as this site's own relay passes it on. A wallet's keys for
 * a deposit, and what reads its notes, are asked of the pool's SDK, which
 * holds them for the site's own wallet and for a wallet extension alike.
 */
import { initializePoseidon } from '@heliuslabs/spr/keypair';
import { PublicKey } from '@solana/web3.js';
import { getBase58Encoder } from '@solana/kit';
import { type EngineLedger, type EngineWallet, derivedDepositKeys } from '../../shared/src/ghost-engine/flows.js';
import { ledgerTransaction } from '../../shared/src/ghost-engine/notes.js';
import { base64ToBytes, wireBase64 } from '../../shared/src/tx.js';
import { connection, priorityMicroLamports } from './chain.js';
import type { Session } from './wallet.js';

/** The wallet of a session, for the engine's flows. */
export async function engineWallet(session: Session): Promise<EngineWallet> {
  // The pool's hash has to be there before an order or a creation is built.
  await initializePoseidon();
  const { ctx } = session;
  return {
    address: session.address,
    shielded: ctx.shielded,
    sign: (transaction) => ctx.sign(transaction),
    depositKeys: derivedDepositKeys(ctx.keys),
    priority: () => ctx.priority?.() ?? priorityMicroLamports(),
    // What reads this wallet's notes: it is asked to decrypt and to derive, and hands out no key.
    keys: ctx.keys,
  };
}

/** The ledger, through this site's relay, for the engine's flows. */
export function engineLedger(): EngineLedger {
  const node = connection();
  const raw = (transaction: Parameters<EngineLedger['send']>[0]): Uint8Array => base64ToBytes(wireBase64(transaction));
  const base58 = getBase58Encoder();
  /**
   * Asks the relay as a node is asked. A transaction of the engine is of a version the wallet library of this
   * site does not read, and what the pool's event needs is how deep each instruction ran: so the node's own
   * answer is read here, by the code the tests run too.
   */
  const ask = async (method: string, params: readonly unknown[]): Promise<unknown> => {
    const asked = await fetch(node.rpcEndpoint, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ jsonrpc: '2.0', id: 1, method, params }) });
    if (!asked.ok) throw new Error(`The ledger did not answer (${asked.status}).`);
    const answer = (await asked.json()) as { result?: unknown; error?: { message?: string } };
    if (answer.error) throw new Error(answer.error.message ?? 'The ledger refused the question.');
    return answer.result;
  };
  return {
    async lifetime() {
      const latest = await node.getLatestBlockhash('confirmed');
      return { blockhash: latest.blockhash as never, lastValidBlockHeight: BigInt(latest.lastValidBlockHeight) };
    },
    // The first send runs the node's own simulation: a transaction that would fail is refused here and never sent.
    send: (transaction) => node.sendRawTransaction(raw(transaction), { preflightCommitment: 'confirmed', maxRetries: 0 }),
    async resend(transaction) {
      await node.sendRawTransaction(raw(transaction), { skipPreflight: true, maxRetries: 0 });
    },
    async outcome(signature) {
      const seen = (await node.getSignatureStatuses([signature], { searchTransactionHistory: true })).value[0];
      if (!seen || (seen.confirmationStatus !== 'confirmed' && seen.confirmationStatus !== 'finalized')) return null;
      return { slot: BigInt(seen.slot), error: seen.err === null ? null : JSON.stringify(seen.err) };
    },
    blockHeight: async () => BigInt(await node.getBlockHeight('confirmed')),
    slot: async () => BigInt(await node.getSlot('confirmed')),
    async account(address) {
      const info = await node.getAccountInfo(new PublicKey(address), 'confirmed');
      return info ? new Uint8Array(info.data) : null;
    },
    balance: async (address) => BigInt(await node.getBalance(new PublicKey(address), 'confirmed')),
    rent: async (bytes) => BigInt(await node.getMinimumBalanceForRentExemption(bytes, 'confirmed')),
    async history(address, limit, before) {
      const listed = await ask('getSignaturesForAddress', [address, { limit, commitment: 'confirmed', ...(before === undefined ? {} : { before }) }]);
      if (!Array.isArray(listed)) throw new Error('The ledger did not list the transactions of that address.');
      return listed.map((entry: { signature?: unknown; slot?: unknown; err?: unknown }) => {
        if (typeof entry.signature !== 'string' || typeof entry.slot !== 'number') throw new Error('The ledger did not list the transactions of that address.');
        return { signature: entry.signature, slot: BigInt(entry.slot), failed: entry.err !== null && entry.err !== undefined };
      });
    },
    async transaction(signature) {
      const answer = await ask('getTransaction', [signature, { encoding: 'json', commitment: 'confirmed', maxSupportedTransactionVersion: 1 }]);
      return answer === null || answer === undefined ? null : ledgerTransaction(answer, signature, (text) => new Uint8Array(base58.encode(text)));
    },
  };
}
V62B_FILE_24
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-pool.ts" <<'V62B_FILE_25'
/**
 * A shielded pool that lets anybody add a token, for a local ledger.
 *
 * The pool takes a token in once it holds an account of its own for it,
 * which an instruction of the pool creates. Who may send that instruction is
 * a switch in the pool's configuration. The ledger a run of the engine starts
 * with has the switch off. The pool's accounts for its three tokens are
 * there from the start, each with the number the pool gave it, and so is the
 * counter the pool takes the next number from: a launch from nothing is not
 * possible on it.
 *
 * This file makes the one account that changes that, from the run's own: the
 * pool's configuration with the one switch on. Nothing else of the run's
 * starting ledger is touched. The switch being on is what the pool's own
 * tooling sets when a pool is created: "governance admits trees and rings,
 * anyone may create an SPL interface".
 *
 * Run as a program, it writes that account into a folder of account files
 * for `solana-test-validator --account-dir`, in place of the run's
 * configuration there:
 *
 *   GHOST_ENGINE_RUN=<candidate> npx tsx tests/ghost-engine-pool.ts <folder>
 */
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { getProtocolConfigAddress, getSplAssetCounterAddress } from '@heliuslabs/spr/addresses';
import { decodeProtocolConfig, decodeSplAssetCounter } from '@heliuslabs/spr/interface';
import { getAddressDecoder, getAddressEncoder } from '@solana/kit';
import { type StartingAccount, same, startingAccounts } from './ghost-engine-run.js';

/** Where the switch is in the 166 bytes of the pool's configuration: after its first byte, five addresses and two other switches. */
export const SWITCH_AT = 163;

/**
 * The configuration of a pool that lets anybody add a token, made from the accounts a run's ledger starts with,
 * and the number that ledger's pool gives the next token it takes in.
 */
export async function openPool(start: readonly StartingAccount[] = startingAccounts()): Promise<{ readonly config: StartingAccount; readonly nextNumber: bigint }> {
  const encode = getAddressEncoder();
  const address = new Uint8Array(encode.encode(await getProtocolConfigAddress()));
  const closed = start.find((account) => same(account.address, address));
  if (!closed || closed.data.length !== 166 || closed.data[0] !== 3) throw new Error('the run does not start with the configuration of the pool');
  const was = decodeProtocolConfig(closed.data);
  if (was.splInterfaceCreationIsPermissionless || closed.data[SWITCH_AT] !== 0) throw new Error('the pool of the run lets anybody add a token already');
  const data = Uint8Array.from(closed.data);
  data[SWITCH_AT] = 1;
  const now = decodeProtocolConfig(data);
  // One switch, and nothing else: every authority and both other switches are the run's.
  const but = (config: ReturnType<typeof decodeProtocolConfig>): string => JSON.stringify({ ...config, splInterfaceCreationIsPermissionless: null });
  if (!now.splInterfaceCreationIsPermissionless || but(now) !== but(was)) throw new Error('the switch is not where this file takes it to be');
  // The counter is the run's own, untouched: the pool numbers SOL 1 and its tokens from 2, so a counter stands at 2 or later.
  const counterAddress = new Uint8Array(encode.encode(await getSplAssetCounterAddress()));
  const counter = start.find((account) => same(account.address, counterAddress));
  if (!counter || !same(counter.owner, closed.owner) || counter.data.length !== 16) throw new Error('the run does not start with the counter of the pool\'s tokens');
  const nextNumber = decodeSplAssetCounter(counter.data).nextId;
  if (nextNumber < 2n) throw new Error('the counter of the run is not one the pool could have left');
  return { config: { ...closed, data }, nextNumber };
}

/** An account as a file for `solana-test-validator --account-dir`: its name, and what is in it. */
export function accountFile(account: StartingAccount): { readonly name: string; readonly text: string } {
  const decode = getAddressDecoder();
  const [pubkey, owner] = [decode.decode(account.address), decode.decode(account.owner)];
  // The epoch is written out as the validator's own files have it: it does not fit a number of JavaScript.
  const text = `{"account": {"data": ["${Buffer.from(account.data).toString('base64')}", "base64"], "executable": false, "lamports": ${account.lamports}, "owner": "${owner}", "rentEpoch": 18446744073709551615}, "pubkey": "${pubkey}"}\n`;
  return { name: `${pubkey}.json`, text };
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const folder = process.argv[2];
  if (!folder || !existsSync(folder)) throw new Error('name the folder of account files the validator will be started with');
  const { config, nextNumber } = await openPool();
  const configFile = accountFile(config);
  if (!existsSync(join(folder, configFile.name))) throw new Error('the folder does not hold the configuration of the pool');
  const before = JSON.parse(readFileSync(join(folder, configFile.name), 'utf8')) as { account: { data: [string, string] } };
  const closed = startingAccounts().find((account) => same(account.address, config.address));
  if (!closed || before.account.data[0] !== Buffer.from(closed.data).toString('base64')) throw new Error('the configuration in the folder is not the run\'s');
  writeFileSync(join(folder, configFile.name), configFile.text);
  console.log(`pool: the configuration ${configFile.name.slice(0, -5)} now lets anybody add a token (byte ${SWITCH_AT}: 0 -> 1, nothing else); the counter of the run is untouched, and the next token gets the number ${nextNumber}`);
}
V62B_FILE_25
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-stand.ts" <<'V62B_FILE_26'
/**
 * A stand for the tests that run the engine's flows on a ledger: a local
 * validator that was started from a run of the engine, the engine's service
 * beside it as a process of its own, this site's routes in front of the
 * service's door, and the run's test wallets as the flows take a wallet.
 *
 * The validator is started by whoever runs the test. The stand brings the
 * ring up on it with the run's own two instructions, starts the service, and
 * stops it again. Nothing here is a test: the tests are in the files that use
 * it.
 */
import { type ChildProcess, spawn } from 'node:child_process';
import { appendFileSync, chmodSync, copyFileSync, mkdirSync, openSync } from 'node:fs';
import type { AddressInfo } from 'node:net';
import { join } from 'node:path';
import { createInterface } from 'node:readline';
import {
  type Address, type Instruction, type KeyPairSigner, type Signature, type Transaction,
  createKeyPairSignerFromPrivateKeyBytes, createSolanaRpc, getAddressDecoder, getAddressEncoder, getBase58Encoder, getBase64EncodedWireTransaction, getSignatureFromTransaction, signBytes,
} from '@solana/kit';
import { ShieldedKeypair, SigningKey, bytes32, ed25519DerivationMessage, initializePoseidon } from '@heliuslabs/spr/keypair';
import { getTreeAddress } from '@heliuslabs/spr/addresses';
import { compressProof } from '@heliuslabs/spr/client';
import { ProverClient } from '@heliuslabs/spr/internal';
import { LocalShieldedKeys } from '@heliuslabs/spr/transaction';
import { LocalKeys, type ProofAuthority, type ProofService } from '@heliuslabs/spr/wallet';
import express from 'express';
import { ghostEngineRouter } from '../server/src/ghost-engine.js';
import { RateLimiter } from '../server/src/http.js';
import { type GhostDoors, ghostDoors } from '../shared/src/ghost-engine/doors.js';
import { type EngineLedger, type EngineWallet, type SpendMeans, derivedDepositKeys } from '../shared/src/ghost-engine/flows.js';
import { ghostTransaction } from '../shared/src/ghost-engine/instructions.js';
import { POOL } from '../shared/src/ghost-engine/mint.js';
import { ledgerTransaction } from '../shared/src/ghost-engine/notes.js';
import type { Prove } from '../shared/src/ghost-engine/spend.js';
import { type EngineConfig, type EngineSite, engineSite } from '../shared/src/ghost-engine/site.js';
import { addSignature } from '../shared/src/signing.js';
import { decompileMessage } from '../shared/src/tx.js';
import { STAND_IN_PROVER, hex, roles, serviceSeed, transaction, walletSeeds } from './ghost-engine-run.js';
import { proofsOnLedger } from './ghost-engine-tree.js';

/** The least fee the engine's runs start the service with, in lamports: an order whose fee would be less is not filled. */
export const LEAST_FEE = 30_000n;

export interface StandOptions {
  /** The run of the engine. */
  readonly run: string;
  /** The validator, started anew from the run's accounts and programs. */
  readonly ledger: string;
  /** The service's program, built from the run's sources. */
  readonly service: string;
  /** A copy of the run's folder of the market relation. */
  readonly relation: string;
  /** A copy of the run's folder of the refund relation: the service pays an order back with it. */
  readonly refund: string;
  /** A folder the stand may fill: the service's work, and what it says. */
  readonly home: string;
  /** How the service shows a market: in steps of so many slots, rounded down to so many digits. */
  readonly stepSlots: number;
  readonly digits: number;
  /** A file every transaction the stand saw confirmed is written to: what it was, its signature, its slot. */
  readonly record?: string | undefined;
  /**
   * Where the pool's prover is, as the pool's SDK takes an address of one: a wallet that spends a note has its
   * proof made there. `STAND_IN_PROVER` for a ledger whose pool program takes no proof. Absent: nothing can be
   * spent on this stand.
   */
  readonly prover?: string | undefined;
}

export { STAND_IN_PROVER };

/**
 * What has the proof of the pool made for a wallet of the stand. The prover is asked by the wallet's own key
 * holder, which puts in the secret the wallet's nullifiers are made of: `holder` makes that key holder for a
 * prover.
 */
export function proving(where: string, holder: (prover: ProofService) => ProofAuthority): Prove {
  if (where === STAND_IN_PROVER) {
    return async (assembled) => ({ a: assembled.publicInputHash, b: new Uint8Array(128), c: new Uint8Array(32), commitment: new Uint8Array(32), commitmentPok: new Uint8Array(32) }) as never;
  }
  const authority = holder(new ProverClient({ url: where, allowInsecureHttp: true }));
  return async (assembled) => {
    try {
      return compressProof(await authority.prove(assembled.proverInputs)) as never;
    } catch (error) {
      // Everything the pool's SDK says of a proof it did not get: its code, its words, and what it was answered.
      const said = error as { readonly code?: unknown; readonly message?: unknown; readonly details?: unknown; readonly cause?: unknown };
      const details = said.details === undefined ? '' : JSON.stringify(said.details, (_, value: unknown) => (typeof value === 'bigint' ? value.toString() : value));
      throw new Error(`the pool's prover at ${where} gave no proof: ${[said.code, said.message, details, said.cause === undefined ? '' : String(said.cause)].filter((part) => typeof part === 'string' && part !== '').join(' | ').slice(0, 900)}`);
    }
  };
}

/** How a test wallet's shielded keys are made: as this site's own wallet makes them, or as it derives a wallet extension's. */
export type WalletKind = 'own' | 'extension';

export interface Stand {
  readonly program: Address;
  /** Where this site's routes to the engine are, over HTTP. */
  readonly url: string;
  readonly site: EngineSite;
  readonly config: EngineConfig;
  /** The door of the service that is for whoever runs it: its status, and a turn of its work. */
  readonly operator: GhostDoors;
  readonly ledger: EngineLedger;
  /** One of the run's test wallets, for the engine's flows. */
  wallet(who: string, kind: WalletKind): EngineWallet;
  /**
   * What a wallet of the stand finds a note's place with: the pool's tree read from this ledger, in place of the
   * pool's indexer. The proof it has made itself, where the stand was told the prover is.
   */
  spend(): SpendMeans;
  /** Counts and records a transaction a flow sent, by the name a test gives it: it has to be confirmed, and not failed. */
  seen(name: string, signature: string): Promise<bigint>;
  /** The data of an account, as the ledger has confirmed it. */
  data(address: Address): Promise<Uint8Array | undefined>;
  /** What a transaction did, as the ledger has it. */
  transaction(signature: string): Promise<{ readonly unitsConsumed: bigint; readonly fee: bigint; readonly instructions: number }>;
  /** How many transactions the stand saw confirmed. */
  sent(): number;
  stop(): Promise<void>;
}

const decode = getAddressDecoder();
const keypair = (seed: Uint8Array): ShieldedKeypair => ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(seed as never));
const text = (v: unknown): string => JSON.stringify(v, (_, x: unknown) => (typeof x === 'bigint' ? x.toString() : x));

/**
 * What a node said of a transaction it would not send on. It runs a transaction before it sends it, and one that
 * fails there is not sent: said here is the error, the programs that failed, and the last lines they wrote.
 */
export function refusal(error: unknown): string {
  const of = (error ?? {}) as { context?: { err?: unknown; logs?: unknown }; cause?: unknown };
  const logs = Array.isArray(of.context?.logs) ? of.context.logs.filter((line): line is string => typeof line === 'string') : [];
  const cut = (line: string): string => line.slice(0, 110);
  return [
    of.cause instanceof Error ? cut(of.cause.message) : of.context?.err === undefined ? '' : cut(text(of.context.err)),
    ...logs.filter((line) => / failed: /.test(line)).slice(-2).map(cut),
    ...logs.filter((line) => line.startsWith('Program log: ')).slice(-2).map(cut),
    cut(error instanceof Error ? error.message : String(error)),
  ].filter((part) => part !== '').join(' | ');
}

/** A local validator, as the engine's flows take a ledger. */
export function ledgerAt(url: string): EngineLedger {
  const rpc = createSolanaRpc(url);
  const base58 = getBase58Encoder();
  /** Asks the node as it is: what it answers is read by the code that a page runs too. */
  const ask = async (method: string, params: readonly unknown[]): Promise<unknown> => {
    const asked = await fetch(url, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ jsonrpc: '2.0', id: 1, method, params }) });
    const answer = (await asked.json()) as { result?: unknown; error?: { message?: string } };
    if (answer.error) throw new Error(`${method}: ${answer.error.message ?? 'the node refused'}`);
    return answer.result;
  };
  return {
    lifetime: async () => (await rpc.getLatestBlockhash({ commitment: 'confirmed' }).send()).value,
    async send(signed: Transaction) {
      await rpc.sendTransaction(getBase64EncodedWireTransaction(signed), { encoding: 'base64', preflightCommitment: 'confirmed' }).send().catch((error: unknown) => {
        throw new Error(refusal(error));
      });
      return getSignatureFromTransaction(signed);
    },
    async outcome(signature) {
      const status = (await rpc.getSignatureStatuses([signature as Signature]).send()).value[0];
      if (!status || (status.confirmationStatus !== 'confirmed' && status.confirmationStatus !== 'finalized')) return null;
      return { slot: status.slot, error: status.err === null ? null : text(status.err) };
    },
    blockHeight: async () => rpc.getBlockHeight({ commitment: 'confirmed' }).send(),
    slot: async () => rpc.getSlot({ commitment: 'confirmed' }).send(),
    async account(address) {
      const got = await rpc.getAccountInfo(address, { encoding: 'base64', commitment: 'confirmed' }).send();
      return got.value === null ? null : new Uint8Array(Buffer.from(got.value.data[0], 'base64'));
    },
    balance: async (address) => (await rpc.getBalance(address, { commitment: 'confirmed' }).send()).value,
    rent: async (bytes) => rpc.getMinimumBalanceForRentExemption(BigInt(bytes)).send(),
    async history(address, limit, before) {
      const listed = (await ask('getSignaturesForAddress', [address, { limit, commitment: 'confirmed', ...(before === undefined ? {} : { before }) }])) as readonly { signature: string; slot: number; err: unknown }[];
      return listed.map((entry) => ({ signature: entry.signature, slot: BigInt(entry.slot), failed: entry.err !== null }));
    },
    async transaction(signature) {
      const answer = await ask('getTransaction', [signature, { encoding: 'json', commitment: 'confirmed', maxSupportedTransactionVersion: 1 }]);
      return answer === null || answer === undefined ? null : ledgerTransaction(answer, signature, (text) => new Uint8Array(base58.encode(text)));
    },
  };
}

/** Brings the ring up, starts the service beside the ledger, and puts this site in front of its door. */
export async function standUp(options: StandOptions): Promise<Stand> {
  await initializePoseidon();
  const rpc = createSolanaRpc(options.ledger);
  const program = decode.decode(new Uint8Array(32).fill(84));
  const signers = new Map<string, KeyPairSigner>();
  /**
   * What a wallet extension hands a page for its shielded keys: the wallet's signature over the pool's derivation
   * message, and nothing else of the wallet. Made here as an extension makes it, with the wallet's own key.
   */
  const derivations = new Map<string, Uint8Array>();
  for (const [who, seed] of Object.entries(walletSeeds())) {
    const signer = await createKeyPairSignerFromPrivateKeyBytes(seed);
    signers.set(who, signer);
    derivations.set(who, new Uint8Array(await signBytes(signer.keyPair.privateKey, ed25519DerivationMessage(bytes32(new Uint8Array(getAddressEncoder().encode(signer.address)))))));
  }
  let sent = 0;
  const seen = (name: string, signature: string, slot: bigint): void => {
    sent += 1;
    if (options.record) appendFileSync(options.record, `${name}\t${signature}\t${slot}\n`);
  };
  const slotNow = async (): Promise<bigint> => rpc.getSlot({ commitment: 'confirmed' }).send();

  const ledger = ledgerAt(options.ledger);

  /** One instruction of the run, signed again by the wallet that paid for it, sent, and confirmed. */
  const again = async (name: string): Promise<void> => {
    const was = decompileMessage(transaction(name).message);
    const instruction: Instruction | undefined = was.instructions[0];
    const signer = [...signers.values()].find((s) => s.address === was.feePayer);
    if (!instruction || !signer) throw new Error(`${name}: the run's transaction has no instruction, or no test wallet paid for it`);
    const latest = await ledger.lifetime();
    const signed = await addSignature(signer, ghostTransaction(instruction, { payer: was.feePayer, lifetime: latest, computeUnits: was.computeUnitLimit ?? 0 }));
    const signature = await ledger.send(signed);
    for (let i = 0; i < 600; i++) {
      const outcome = await ledger.outcome(signature);
      if (outcome) {
        if (outcome.error !== null) throw new Error(`${name}: the transaction failed on the ledger: ${outcome.error}`);
        return seen(name, signature, outcome.slot);
      }
      await new Promise((resolve) => setTimeout(resolve, 100));
    }
    throw new Error(`${name}: the transaction was not confirmed within a minute`);
  };

  /** Does the node hand out the block of a slot? One it has confirmed and cannot read back is answered with nothing. */
  const handsOut = async (slot: bigint): Promise<boolean> => {
    const asked = await fetch(options.ledger, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ jsonrpc: '2.0', id: 1, method: 'getBlock', params: [Number(slot), { encoding: 'json', transactionDetails: 'none', rewards: false, commitment: 'confirmed', maxSupportedTransactionVersion: 1 }] }),
    });
    const answer = (await asked.json()) as { result?: unknown };
    return answer.result !== undefined && answer.result !== null;
  };

  if ((await rpc.getVersion().send())['solana-core'] !== '4.3.2') throw new Error('the validator is not the one the run was made on');
  // The first slot the service reads. A local validator begins with a jump to its first slot, and the block right
  // after the jump is one it never hands out: the service would wait for it and give up. So the service begins at
  // a slot whose block the node does hand out, and everything a test does comes after it.
  let first = (await slotNow()) + 1n;
  for (let waited = 0; ; waited++) {
    if ((await slotNow()) > first && (await handsOut(first))) break;
    if ((await slotNow()) > first + 2n) first += 1n;
    if (waited > 600) throw new Error('the validator hands out no block');
    await new Promise((resolve) => setTimeout(resolve, 100));
  }
  await again('registration');
  await again('activation');

  // The service: its master secret in a file nobody else can read, the platform's address, the circuit tool and
  // the market relation, a folder for its work, the least fee, its node, the first slot it reads, how often it
  // looks at a delivery and at its door, its door on a port of its own choosing, no work unless it is asked, the
  // step and the digits of what it shows, no indexer -- on a ledger this young the first tree of spent notes is
  // the ledger's --, and the refund relation, with which it pays back an order whose last slot has passed.
  mkdirSync(join(options.home, 'work'), { recursive: true });
  copyFileSync(join(options.run, 'fixtures', 'master.txt'), join(options.home, 'master.txt'));
  chmodSync(join(options.home, 'master.txt'), 0o600);
  const platform = keypair(walletSeeds()['platform'] ?? new Uint8Array(32)).shieldedAddress();
  const service = keypair(serviceSeed()).shieldedAddress();
  const says = openSync(join(options.home, 'service.stderr.txt'), 'a');
  const child: ChildProcess = spawn(
    options.service,
    [join(options.home, 'master.txt'), hex(platform.toBytes()), join(options.run, 'tools', 'xark'), options.relation, join(options.home, 'work'), LEAST_FEE.toString(), options.ledger, first.toString(), '100', '127.0.0.1:0', '0', options.stepSlots.toString(), options.digits.toString(), '-', options.refund],
    { env: { PATH: process.env['PATH'] ?? '', HOME: options.home, LANG: 'C.UTF-8', ZOLANA_PROVER_URL: 'http://127.0.0.1:3001', NO_PROXY: '127.0.0.1,localhost', no_proxy: '127.0.0.1,localhost' }, stdio: ['ignore', 'pipe', says] },
  );
  const endService = async (): Promise<void> => {
    if (child.exitCode !== null) return;
    const ended = new Promise((resolve) => child.once('exit', resolve));
    child.kill('SIGTERM');
    await Promise.race([ended, new Promise((resolve) => setTimeout(resolve, 5_000))]);
    if (child.exitCode === null) child.kill('SIGKILL');
  };
  let closeSite: (() => Promise<void>) | undefined;
  try {
    const ready = await new Promise<string>((resolve, reject) => {
      const lines = createInterface({ input: child.stdout ?? process.stdin });
      const late = setTimeout(() => reject(new Error('the service did not say that it is ready within two minutes: see service.stderr.txt in its folder')), 120_000);
      lines.once('line', (line) => {
        clearTimeout(late);
        resolve(line);
      });
      child.once('exit', (code) => reject(new Error(`the service ended before it was ready (it gave ${code}): see service.stderr.txt in its folder`)));
    });
    const door = /^READY door=(127\.0\.0\.1:\d+) wallet=([0-9a-f]{64}) address=([0-9a-f]{198})$/.exec(ready);
    // The service is the wallet and the address its master secret makes it: the keys this repository derives from
    // the same secret are the same keys.
    if (!door || door[2] !== roles()['service']?.solana || door[3] !== hex(service.toBytes())) throw new Error(`the service is not the one the run's master secret makes: ${ready.slice(0, 200)}`);
    const operator = ghostDoors({ baseUrl: `http://${door[1]}`, timeoutMs: 300_000 });

    // This site, with nothing but the address of the service's door and what a wallet has to know of the engine.
    const app = express();
    app.use('/api/ghost-engine', ghostEngineRouter(`http://${door[1]}`, new RateLimiter(), { engine: { program, service: door[3], platform: hex(platform.toBytes()) } }));
    const server = app.listen(0, '127.0.0.1');
    await new Promise<void>((resolve, reject) => {
      server.once('listening', resolve);
      server.once('error', reject);
    });
    closeSite = () => new Promise<void>((resolve, reject) => server.close((error) => (error ? reject(error) : resolve())));
    const url = `http://127.0.0.1:${(server.address() as AddressInfo).port}/api/ghost-engine`;
    const site = engineSite({ baseUrl: url });
    const config = await site.config();

    return {
      program,
      url,
      site,
      config,
      operator,
      ledger,
      wallet(who, kind) {
        const seed = walletSeeds()[who];
        const signer = signers.get(who);
        const derivation = derivations.get(who);
        if (!seed || !signer || !derivation) throw new Error(`the run has no test wallet ${who}`);
        // As this site's own wallet: the shielded keypair of the seed. As a wallet extension's: the keys the pool's
        // SDK derives from the wallet's signature over the pool's derivation message, which is all a page gets.
        const keys = kind === 'own' ? LocalShieldedKeys.fromKeypair(keypair(seed)) : LocalShieldedKeys.fromDerivationSeed({ solanaPublicKey: signer.address, derivationSeed: derivation });
        return {
          address: signer.address,
          shielded: keys.address(),
          depositKeys: derivedDepositKeys(keys),
          sign: (unsigned) => addSignature(signer, unsigned),
          keys,
          signMessage: async (message) => new Uint8Array(await signBytes(signer.keyPair.privateKey, message)),
          // The same keys again, as a holder that can also have a proof made: for a spend, where a prover was named.
          ...(options.prover === undefined ? {} : { prove: proving(options.prover, (prover) => (kind === 'own' ? LocalKeys.fromKeypair(keypair(seed), prover) : LocalKeys.fromDerivationSeed({ solanaPublicKey: signer.address, derivationSeed: derivation }, prover))) }),
        };
      },
      spend() {
        return { proofs: proofsOnLedger(ledger, POOL, program, getTreeAddress(0)) };
      },
      async seen(name, signature) {
        const outcome = await ledger.outcome(signature);
        if (!outcome || outcome.error !== null) throw new Error(`${name}: the ledger has not confirmed ${signature}, or it failed there`);
        seen(name, signature, outcome.slot);
        return outcome.slot;
      },
      async data(address) {
        return (await ledger.account(address)) ?? undefined;
      },
      async transaction(signature) {
        const got = await rpc.getTransaction(signature as Signature, { commitment: 'confirmed', encoding: 'json', maxSupportedTransactionVersion: 1 as never }).send();
        if (!got || !got.meta) throw new Error(`the ledger has no transaction ${signature}`);
        return { unitsConsumed: BigInt(got.meta.computeUnitsConsumed ?? 0n), fee: BigInt(got.meta.fee), instructions: got.transaction.message.instructions.length };
      },
      sent: () => sent,
      async stop() {
        if (closeSite) await closeSite();
        await endService();
      },
    };
  } catch (error) {
    if (closeSite) await closeSite().catch(() => undefined);
    await endService();
    throw error;
  }
}
V62B_FILE_26
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-mint.test.ts" <<'V62B_FILE_27'
/**
 * The mint of a launch and the pool's own account for a token, on paper:
 * the instructions byte for byte where the token program fixes them, and
 * every address and every reading held against what a run of the engine
 * starts with, where `GHOST_ENGINE_RUN` names one.
 */
import { getProtocolConfigAddress, getSplAssetCounterAddress, getSplAssetRegistryAddress } from '@heliuslabs/spr/addresses';
import { AccountRole, createKeyPairSignerFromPrivateKeyBytes, getAddressDecoder, getAddressEncoder } from '@solana/kit';
import { describe, expect, it } from 'vitest';
import { drawMintSeed } from '../shared/src/ghost-engine/draw.js';
import { SYSTEM_PROGRAM, TOKEN_PROGRAM } from '../shared/src/ghost-engine/instructions.js';
import {
  MINT_BYTES, anybodyMayAddATokenToThePool, launchMintAddress, launchMintInstructions, poolAccountAddress, poolAccountInstruction, poolConfigAddress, readLaunchMint,
} from '../shared/src/ghost-engine/mint.js';
import { SUPPLY } from '../shared/src/ghost-engine/profile.js';
import { openPool } from './ghost-engine-pool.js';
import { NO_RUN, RUN, hex, markets, roles, same, startingAccounts, unhex } from './ghost-engine-run.js';

const decode = getAddressDecoder();
const encode = getAddressEncoder();
const bytesOf = (address: string): Uint8Array => new Uint8Array(encode.encode(address as never));
const le = (n: bigint, bytes: number): number[] => Array.from({ length: bytes }, (_, i) => Number((n >> BigInt(8 * i)) & 0xffn));
const ASSOCIATED = 'ATokenGPvbdGVxr1b2hvZbsiqW5xWH25efTNsLJA8knL';
const RENT = 1_461_600n;

/** A mint as the token program lays it out: who may mint, the supply, the decimals, whether it is initialized, who may freeze. */
function mintBytes(of: { authority?: Uint8Array; supply?: bigint; decimals?: number; initialized?: boolean; freeze?: Uint8Array }): Uint8Array {
  const out = new Uint8Array(MINT_BYTES);
  if (of.authority) out.set([1, 0, 0, 0, ...of.authority], 0);
  out.set(le(of.supply ?? SUPPLY, 8), 36);
  out[44] = of.decimals ?? 6;
  out[45] = of.initialized === false ? 0 : 1;
  if (of.freeze) out.set([1, 0, 0, 0, ...of.freeze], 46);
  return out;
}

describe('the mint of a launch', () => {
  it('is four instructions its creator alone signs: the account, the mint, her token account, the whole supply', async () => {
    const creator = (await createKeyPairSignerFromPrivateKeyBytes(new Uint8Array(32).fill(21))).address;
    const seed = '0123456789abcdef0123456789abcdef';
    const made = await launchMintInstructions(creator, seed, RENT);
    expect(made.mint).toBe(await launchMintAddress(creator, seed));
    expect(made.instructions.map((i) => i.programAddress)).toEqual([SYSTEM_PROGRAM, TOKEN_PROGRAM, ASSOCIATED, TOKEN_PROGRAM]);
    const [account, mint, token, supply] = made.instructions;
    // The system program: create an account at an address made from a seed. The base, the seed, what it must hold, its size, its owner.
    expect(Array.from(account?.data ?? [])).toEqual([3, 0, 0, 0, ...bytesOf(creator), ...le(32n, 8), ...new TextEncoder().encode(seed), ...le(RENT, 8), ...le(BigInt(MINT_BYTES), 8), ...bytesOf(TOKEN_PROGRAM)]);
    expect(account?.accounts).toEqual([{ address: creator, role: AccountRole.WRITABLE_SIGNER }, { address: made.mint, role: AccountRole.WRITABLE }]);
    // The token program: a mint of six decimals that its creator may mint and nobody may freeze. As the engine's own run makes its mints.
    // The engine's run sends the same 35 bytes; what this library adds after them is the place of the key nobody has.
    expect(Array.from(mint?.data?.subarray(0, 35) ?? [])).toEqual([20, 6, ...bytesOf(creator), 0]);
    expect(Array.from(mint?.data?.subarray(35) ?? [1]).every((b) => b === 0)).toBe(true);
    expect(mint?.accounts).toEqual([{ address: made.mint, role: AccountRole.WRITABLE }]);
    // Her own token account for it, where there is none yet.
    expect(Array.from(token?.data ?? [])).toEqual([1]);
    expect(token?.accounts?.map((a) => a.address)).toEqual([creator, made.tokenAccount, creator, made.mint, SYSTEM_PROGRAM, TOKEN_PROGRAM]);
    // The whole supply, minted into it.
    expect(Array.from(supply?.data ?? [])).toEqual([7, ...le(SUPPLY, 8)]);
    expect(supply?.accounts).toEqual([{ address: made.mint, role: AccountRole.WRITABLE }, { address: made.tokenAccount, role: AccountRole.WRITABLE }, { address: creator, role: AccountRole.READONLY_SIGNER }]);
    // Nobody signs but the creator.
    const signers = new Set(made.instructions.flatMap((i) => (i.accounts ?? []).filter((a) => a.role === AccountRole.WRITABLE_SIGNER || a.role === AccountRole.READONLY_SIGNER).map((a) => a.address)));
    expect([...signers]).toEqual([creator]);
  });

  it('is another mint for another seed and for another creator, and a drawn seed is one the system program takes', async () => {
    const [a, b] = [(await createKeyPairSignerFromPrivateKeyBytes(new Uint8Array(32).fill(21))).address, (await createKeyPairSignerFromPrivateKeyBytes(new Uint8Array(32).fill(22))).address];
    const seeds = [drawMintSeed(), drawMintSeed()];
    for (const seed of seeds) expect(seed).toMatch(/^[0-9a-f]{32}$/);
    expect(seeds[0]).not.toBe(seeds[1]);
    const mints = new Set([await launchMintAddress(a, seeds[0] ?? ''), await launchMintAddress(a, seeds[1] ?? ''), await launchMintAddress(b, seeds[0] ?? '')]);
    expect(mints.size).toBe(3);
    await expect(launchMintAddress(a, 'A seed with spaces')).rejects.toThrow(RangeError);
    await expect(launchMintInstructions(a, seeds[0] ?? '', 0n)).rejects.toThrow(RangeError);
  });

  it('is read as the GHOST program reads it before it creates a market', () => {
    const creator = new Uint8Array(32).fill(9);
    expect(readLaunchMint(mintBytes({ authority: creator }))).toEqual({ ready: true, authority: decode.decode(creator) });
    // After the market is created nobody may mint: the supply is final.
    expect(readLaunchMint(mintBytes({}))).toEqual({ ready: true, authority: null });
    expect(readLaunchMint(mintBytes({ authority: creator, decimals: 9 }))).toEqual({ ready: false, why: 'decimals' });
    expect(readLaunchMint(mintBytes({ authority: creator, supply: SUPPLY - 1n }))).toEqual({ ready: false, why: 'supply' });
    expect(readLaunchMint(mintBytes({ authority: creator, supply: 0n }))).toEqual({ ready: false, why: 'supply' });
    expect(readLaunchMint(mintBytes({ authority: creator, freeze: creator }))).toEqual({ ready: false, why: 'can_freeze' });
    expect(readLaunchMint(mintBytes({ authority: creator, initialized: false }))).toEqual({ ready: false, why: 'not_initialized' });
    expect(readLaunchMint(new Uint8Array(165))).toEqual({ ready: false, why: 'not_a_mint' });
    expect(readLaunchMint(new Uint8Array(0))).toEqual({ ready: false, why: 'not_a_mint' });
  });
});

describe('the pool\'s own account for a token', () => {
  it('is created by one instruction of the pool: the accounts the pool reads, in its order, and one byte', async () => {
    const payer = (await createKeyPairSignerFromPrivateKeyBytes(new Uint8Array(32).fill(21))).address;
    const mint = await launchMintAddress(payer, 'a'.repeat(32));
    const made = await poolAccountInstruction(payer, mint);
    expect(made.programAddress).toBe('ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW');
    // Who pays and signs, the pool's configuration, the counter of its tokens, the token's entry, the mint, the
    // account itself, the system program, the token program.
    expect(made.accounts).toEqual([
      { address: payer, role: AccountRole.WRITABLE_SIGNER },
      { address: await getProtocolConfigAddress(), role: AccountRole.READONLY },
      { address: await getSplAssetCounterAddress(), role: AccountRole.WRITABLE },
      { address: await getSplAssetRegistryAddress(mint), role: AccountRole.WRITABLE },
      { address: mint, role: AccountRole.READONLY },
      { address: await poolAccountAddress(mint), role: AccountRole.WRITABLE },
      { address: SYSTEM_PROGRAM, role: AccountRole.READONLY },
      { address: TOKEN_PROGRAM, role: AccountRole.READONLY },
    ]);
    // The pool's number for this instruction, in the version of the pool the engine is built for, and nothing after it.
    expect(Array.from(made.data ?? [])).toEqual([7]);
    expect(await poolConfigAddress()).toBe(await getProtocolConfigAddress());
  });
});

describe.skipIf(!RUN)('a mint and the pool, against what a run of the engine starts with', () => {
  it('reads the three mints of the run as ready, with the run\'s creator still able to mint', () => {
    const start = startingAccounts();
    const creator = decode.decode(unhex(roles()['creator']?.solana ?? ''));
    const of = Object.values(markets());
    expect(of.length).toBe(3);
    for (const market of of) {
      const account = start.find((a) => same(a.address, market.mint));
      expect(account, hex(market.mint)).toBeDefined();
      expect(hex(account?.owner ?? new Uint8Array())).toBe(hex(bytesOf(TOKEN_PROGRAM)));
      expect(readLaunchMint(account?.data ?? new Uint8Array())).toEqual({ ready: true, authority: creator });
    }
  });

  it('finds the pool\'s account for each token of the run where the run has it', async () => {
    const start = startingAccounts();
    for (const market of Object.values(markets())) {
      const at = bytesOf(await poolAccountAddress(decode.decode(market.mint)));
      const account = start.find((a) => same(a.address, at));
      // A token account of that mint, where the run's own code put the pool's.
      expect(account?.data.length, hex(market.mint)).toBe(165);
      expect(hex(account?.data.subarray(0, 32) ?? new Uint8Array())).toBe(hex(market.mint));
    }
  });

  it('reads the pool\'s switch: off on the ledger the run starts with, on in a pool that lets anybody add a token, and nothing else is different', async () => {
    const start = startingAccounts();
    const at = bytesOf(await poolConfigAddress());
    const closed = start.find((a) => same(a.address, at));
    expect(closed).toBeDefined();
    expect(anybodyMayAddATokenToThePool(closed?.data ?? new Uint8Array())).toBe(false);
    const counterAt = bytesOf(await getSplAssetCounterAddress());
    const { config, nextNumber } = await openPool(start);
    expect(anybodyMayAddATokenToThePool(config.data)).toBe(true);
    const differ = Array.from(config.data, (b, i) => (b === closed?.data[i] ? -1 : i)).filter((i) => i >= 0);
    expect(differ).toEqual([163]);
    expect([hex(config.address), hex(config.owner), config.lamports]).toEqual([hex(closed?.address ?? at), hex(closed?.owner ?? at), closed?.lamports]);
    // The counter the pool numbers its tokens with is the run's own: where the pool's SDK looks for it, the pool's,
    // and past the three tokens the run starts with.
    const counter = start.find((a) => same(a.address, counterAt));
    expect([hex(counter?.owner ?? at), hex(counter?.data ?? at)]).toEqual([hex(closed?.owner ?? at), '06000000000000000500000000000000']);
    expect(nextNumber).toBe(5n);
  });
});

if (!RUN) describe('a mint and the pool, against what a run of the engine starts with', () => {
  it.skip(NO_RUN, () => {});
});
V62B_FILE_27
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-flows.test.ts" <<'V62B_FILE_28'
/**
 * What a wallet does at the GHOST engine, on paper: a launch, a purchase, a
 * creator asking for her fees, each with a ledger and a site that answer as
 * this file tells them to. What the flows send is taken apart and read; what
 * they do when a ledger refuses, fails, or never confirms is held to what
 * they say they do. The same flows run on a real ledger, with the engine's
 * service, in `ghost-engine-launch.test.ts`.
 */
import { getTreeAddress } from '@heliuslabs/spr/addresses';
import { ShieldedKeypair, SigningKey, X25519PublicKey, bytes32, ed25519DerivationMessage, initializePoseidon } from '@heliuslabs/spr/keypair';
import { AssetRegistry, LocalShieldedKeys, Mint, ProofInputUtxo, SOL_MINT, Utxo } from '@heliuslabs/spr/transaction';
import { type Address, type Blockhash, type Transaction, createKeyPairSignerFromPrivateKeyBytes, getAddressDecoder, getAddressEncoder, getSignatureFromTransaction, signBytes } from '@solana/kit';
import { beforeAll, describe, expect, it } from 'vitest';
import type { DoorInstruction } from '../shared/src/ghost-engine/doors.js';
import {
  type EngineLedger, type EngineWallet, type LaunchStep, FlowError, HISTORY_PAGE, askForFees, buy, buyWithNote, derivedDepositKeys, land, launch, launchCost, launchFormProblem, limitWithTolerance, openMarket, paid,
  sell, type SpendMeans, takeOut,
} from '../shared/src/ghost-engine/flows.js';
import { COMPUTE_UNITS, SYSTEM_PROGRAM, TOKEN_PROGRAM, publicOrderInstruction } from '../shared/src/ghost-engine/instructions.js';
import { launchMintAddress, poolAccountAddress, poolConfigAddress, poolNumberAddress, readPoolNumber } from '../shared/src/ghost-engine/mint.js';
import { type LedgerTransaction, type PaidNote, readTransact } from '../shared/src/ghost-engine/notes.js';
import { SOL_ASSET, depositNoteHash, marketAddress, orderHash, publicOrderNote, ringElement } from '../shared/src/ghost-engine/order.js';
import { type Assembled, noteExitInputs, noteExitOutputs, noteOrderOutputs } from '../shared/src/ghost-engine/spend.js';
import { SUPPLY } from '../shared/src/ghost-engine/profile.js';
import { type EngineConfig, type EngineSite, EngineUnavailable, type Estimate, type Opening } from '../shared/src/ghost-engine/site.js';
import { addSignature } from '../shared/src/signing.js';
import { decompileMessage, messageBytesOf } from '../shared/src/tx.js';
import { emptyNullifierRoot, spendProof } from './ghost-engine-tree.js';

const decode = getAddressDecoder();
const encode = getAddressEncoder();
const hex = (bytes: Uint8Array): string => Buffer.from(bytes).toString('hex');
const PROGRAM = decode.decode(new Uint8Array(32).fill(84));
const POOL = 'ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW';
const ASSOCIATED = 'ATokenGPvbdGVxr1b2hvZbsiqW5xWH25efTNsLJA8knL';
const keypair = (n: number): ShieldedKeypair => ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(new Uint8Array(32).fill(n) as never));
const quick = { sleep: async () => undefined, pollMs: 400 };
/** The pool's configuration with only its last switch set: anybody may add a token. And with none set. */
const poolConfig = (open: boolean): Uint8Array => Uint8Array.from({ length: 166 }, (_, i) => (i === 0 ? 3 : i === 163 ? Number(open) : i === 164 ? 1 : 0));

let config: EngineConfig;

interface Told {
  /** The node refuses what it is sent, with these words. */
  refuse?: string;
  /** How a transaction ends on the ledger, by the order it was sent in: an error, or `null` for none. Absent: none. */
  ends?: readonly (string | null)[];
  /** The ledger never confirms anything, and time passes. */
  never?: boolean;
  /** How many times a transaction is asked for before the ledger has it. */
  after?: number;
  accounts?: ReadonlyMap<string, Uint8Array>;
  lamports?: bigint;
  /** What single addresses hold, where it is not what every address holds. */
  holds?: ReadonlyMap<string, bigint>;
  /** Transactions no history lists, by signature: a wallet's own. */
  others?: Readonly<Record<string, { readonly slot: bigint; readonly failed: boolean }>>;
  /** Every transaction that names the address somebody asks the history of, the newest first. */
  history?: readonly { readonly signature: string; readonly slot: bigint; readonly failed: boolean }[];
  /** Transactions the ledger lists and does not hand out. */
  lost?: readonly string[];
}

function ledgerThat(told: Told = {}) {
  const sent: Transaction[] = [];
  const asked = new Map<string, number>();
  /** What was asked of the history, and which transactions were asked for, in order. */
  const pages: string[] = [];
  const fetched: string[] = [];
  let resent = 0;
  let height = 100n;
  let hashes = 0;
  const ledger: EngineLedger = {
    // Another blockhash each time, as on a ledger: the same instruction sent twice is two transactions.
    lifetime: async () => ({ blockhash: decode.decode(new Uint8Array(32).fill(++hashes)) as string as Blockhash, lastValidBlockHeight: 150n }),
    async send(transaction) {
      if (told.refuse) throw new Error(told.refuse);
      sent.push(transaction);
      return getSignatureFromTransaction(transaction);
    },
    async resend() {
      resent += 1;
    },
    async outcome(signature) {
      const times = (asked.get(signature) ?? 0) + 1;
      asked.set(signature, times);
      if (told.never) {
        height += 30n;
        return null;
      }
      if (times < (told.after ?? 1)) return null;
      const which = sent.findIndex((t) => getSignatureFromTransaction(t) === signature);
      return { slot: 700n + BigInt(which), error: told.ends?.[which] ?? null };
    },
    blockHeight: async () => height,
    slot: async () => 5_000n,
    account: async (address) => told.accounts?.get(address) ?? null,
    balance: async (address) => told.holds?.get(address) ?? told.lamports ?? 1_000_000_000_000n,
    rent: async (bytes) => BigInt((128 + bytes) * 6_960),
    async history(address, limit, before) {
      pages.push(`${address} ${limit} ${before ?? '-'}`);
      const all = told.history ?? [];
      const from = before === undefined ? 0 : all.findIndex((entry) => entry.signature === before) + 1;
      return all.slice(from, from + limit);
    },
    async transaction(signature): Promise<LedgerTransaction | null> {
      fetched.push(signature);
      const other = told.others?.[signature];
      const entry = (told.history ?? []).find((one) => one.signature === signature) ?? (other === undefined ? undefined : { signature, ...other });
      // A transaction that ran nothing of the pool: there is nothing in it to try.
      return !entry || told.lost?.includes(signature) ? null : { signature, slot: entry.slot, failed: entry.failed, groups: [] };
    },
  };
  /** What was sent, each transaction as its instructions: the program of each, and its data. */
  const read = () => sent.map((t) => decompileMessage(messageBytesOf(t)).instructions.map((i) => ({ program: i.programAddress, data: Array.from(i.data ?? []), accounts: (i.accounts ?? []).map((a) => a.address) })));
  return { ledger, sent, read, pages, fetched, resent: () => resent, units: () => sent.map((t) => decompileMessage(messageBytesOf(t)).computeUnitLimit) };
}

async function walletOf(n: number, told: { noPlace?: boolean; noProof?: boolean } = {}): Promise<EngineWallet & { signed(): number; messages(): number[]; proved(): string[]; digests(): Uint8Array[]; stated(): Assembled[] }> {
  const signer = await createKeyPairSignerFromPrivateKeyBytes(new Uint8Array(32).fill(n));
  const keys = keypair(n);
  let signed = 0;
  const messages: number[] = [];
  const proved: string[] = [];
  const digests: Uint8Array[] = [];
  const stated: Assembled[] = [];
  return {
    // A proof that proves nothing: marked bytes where a proof goes, and what it was asked to be of.
    async prove(assembled) {
      proved.push(String((assembled.proverInputs as { circuit?: unknown }).circuit));
      stated.push(assembled);
      if (told.noProof) throw new Error('the prover is away');
      return { a: new Uint8Array(32).fill(0xa1), b: new Uint8Array(128).fill(0xb2), c: new Uint8Array(32).fill(0xc3), commitment: new Uint8Array(32).fill(0xd4), commitmentPok: new Uint8Array(32).fill(0xe5) } as never;
    },
    proved: () => proved,
    stated: () => stated,
    digests: () => digests,
    async signMessage(message) {
      messages.push(message.length);
      digests.push(Uint8Array.from(message));
      return new Uint8Array(await signBytes(signer.keyPair.privateKey, message));
    },
    messages: () => messages,
    address: signer.address,
    shielded: keys.shieldedAddress(),
    depositKeys: derivedDepositKeys(LocalShieldedKeys.fromKeypair(keys)),
    sign(transaction) {
      signed += 1;
      return addSignature(signer, transaction);
    },
    keys: LocalShieldedKeys.fromKeypair(keys),
    signed: () => signed,
  };
}

function siteThat(told: { quote?: Estimate; openings?: readonly (Opening | Error)[]; registers?: boolean | Error } = {}): EngineSite & { asked: string[] } {
  const asked: string[] = [];
  let openings = 0;
  return {
    asked,
    config: async () => config,
    market: async () => ({ shown: false, why: 'no_such_market' }),
    async quote(mint, side, amount) {
      asked.push(`quote ${mint} ${side} ${amount}`);
      return told.quote ?? { quoted: false, why: 'not_open' };
    },
    async opening(mint) {
      asked.push(`opening ${mint}`);
      const next = told.openings?.[Math.min(openings, (told.openings?.length ?? 1) - 1)] ?? { ready: false, why: 'the_supply_is_not_there' };
      openings += 1;
      if (next instanceof Error) throw next;
      return next;
    },
    async register(shielded) {
      asked.push(`register ${hex(shielded.toBytes()).length}`);
      if (told.registers instanceof Error) throw told.registers;
      return told.registers ?? true;
    },
    async askForFees(mint) {
      asked.push(`fees ${mint}`);
      return 'queued';
    },
  };
}

/** An opening as the service hands one out: an instruction of the GHOST program that only the creator signs. */
const openingFor = (creator: Address, signer: Address = creator): DoorInstruction => ({
  program: hex(new Uint8Array(encode.encode(PROGRAM))),
  data: '18c0ffee',
  accounts: [{ key: 'ab'.repeat(32), signer: false, writable: true }, { key: hex(new Uint8Array(encode.encode(signer))), signer: true, writable: true }, { key: hex(new Uint8Array(encode.encode(creator))), signer: false, writable: false }],
});

beforeAll(async () => {
  await initializePoseidon();
  config = { program: PROGRAM, service: keypair(90).shieldedAddress(), platform: keypair(91).shieldedAddress() };
});

describe('a transaction of a flow', () => {
  it('is signed, sent, and stayed with until the ledger has confirmed it', async () => {
    const wallet = await walletOf(21);
    const { ledger, sent, units } = ledgerThat({ after: 3 });
    const landed = await land(wallet, ledger, 'order', [{ programAddress: PROGRAM, accounts: [], data: Uint8Array.of(9) }], 200_000, quick);
    expect(landed).toEqual({ signature: getSignatureFromTransaction(sent[0] as Transaction), slot: 700n });
    expect([sent.length, wallet.signed(), units()[0]]).toEqual([1, 1, 200_000]);
    // What it offers for its units is what the engine's own runs offer: a thousandth of a lamport each.
    expect(decompileMessage(messageBytesOf(sent[0] as Transaction)).priorityFeeLamports).toBe(200n);
  });

  it('says so when the node takes nothing, when the ledger fails it, and when it can no longer be confirmed', async () => {
    const wallet = await walletOf(21);
    const one = [{ programAddress: PROGRAM, accounts: [], data: Uint8Array.of(9) }];
    await expect(land(wallet, ledgerThat({ refuse: 'simulation failed: custom program error 0x1cf4' }).ledger, 'order', one, 200_000, quick)).rejects.toMatchObject({ code: 'NOT_SENT', step: 'order', said: expect.stringContaining('0x1cf4') });
    await expect(land(wallet, ledgerThat({ ends: ['{"InstructionError":[0,{"Custom":7413}]}'] }).ledger, 'market', one, 200_000, quick)).rejects.toMatchObject({ code: 'FAILED', step: 'market', said: expect.stringContaining('7413') });
    await expect(land(wallet, ledgerThat({ never: true }).ledger, 'opening', one, 200_000, quick)).rejects.toMatchObject({ code: 'EXPIRED', step: 'opening' });
  });

  it('is sent again while it waits, since a network may drop what it was sent once', async () => {
    const wallet = await walletOf(21);
    const at = ledgerThat({ after: 12 });
    await land(wallet, at.ledger, 'order', [{ programAddress: PROGRAM, accounts: [], data: Uint8Array.of(9) }], 200_000, quick);
    expect(at.resent()).toBe(2);
    expect(at.sent.length).toBe(1);
  });
});

describe('the limit of an order', () => {
  it('is the estimate and a tolerance, rounded against whoever makes the order', () => {
    expect(limitWithTolerance('buy', 1_000n, 300)).toBe(1_030n);
    expect(limitWithTolerance('buy', 1_001n, 300)).toBe(1_032n);
    expect(limitWithTolerance('buy', 34_650_000_000n, 0)).toBe(34_650_000_000n);
    expect(limitWithTolerance('sell', 1_000n, 300)).toBe(970n);
    expect(limitWithTolerance('sell', 1_001n, 300)).toBe(971n);
    for (const no of [-1, 1.5, 5_001]) expect(() => limitWithTolerance('buy', 1_000n, no)).toThrow(RangeError);
    expect(() => limitWithTolerance('buy', 0n, 300)).toThrow(RangeError);
  });
});

describe('a launch form', () => {
  it('is refused here for what the GHOST program would refuse it for', () => {
    const good = { name: 'Ghost Cat', symbol: 'GCAT', link: 'https://example.org/gcat', bps: 300 } as const;
    expect(launchFormProblem(good)).toBeNull();
    expect(launchFormProblem({ ...good, link: '' })).toBeNull();
    expect(launchFormProblem({ ...good, name: 'x'.repeat(32), symbol: 'A1B2C3D4E5' })).toBeNull();
    expect(launchFormProblem({ ...good, name: '' })).toMatch(/name/);
    expect(launchFormProblem({ ...good, name: 'x'.repeat(33) })).toMatch(/name/);
    // 32 bytes, not 32 characters.
    expect(launchFormProblem({ ...good, name: 'ü'.repeat(17) })).toMatch(/name/);
    expect(launchFormProblem({ ...good, name: 'two\nlines' })).toMatch(/name/);
    for (const symbol of ['', 'gcat', 'G CAT', 'ABCDEFGHIJK', 'GÄT']) expect(launchFormProblem({ ...good, symbol }), symbol).toMatch(/symbol/);
    expect(launchFormProblem({ ...good, link: 'x'.repeat(201) })).toMatch(/link/);
    expect(launchFormProblem({ ...good, bps: 250 as never })).toMatch(/fee/);
  });
});

describe('a wallet\'s keys for a deposit', () => {
  it('are the keys of its shielded keypair, whether the pool\'s SDK holds that keypair or one signature of the wallet', async () => {
    const maker = keypair(33);
    const signer = await createKeyPairSignerFromPrivateKeyBytes(new Uint8Array(32).fill(33));
    const terms = { side: 'buy' as const, limit: 123_456_789n, lastSlot: 9_000n, nonce: 42n, pay: maker.shieldedAddress() };
    const order = { market: await marketAddress(PROGRAM, decode.decode(new Uint8Array(32).fill(72)), config.service.viewingPublicKey.toBytes()), terms, lamports: 2_000_000_000n, blinding: new Uint8Array(32).fill(1).fill(0, 0, 1), salt: new Uint8Array(16).fill(2), viewTag: new Uint8Array(32).fill(3).fill(0, 0, 1) };
    const derived = derivedDepositKeys(LocalShieldedKeys.fromKeypair(maker));
    const [own, asked] = [await publicOrderInstruction(PROGRAM, signer.address, maker, order), await publicOrderInstruction(PROGRAM, signer.address, await derived([orderHash(terms)]), order)];
    expect(hex(new Uint8Array(asked.instruction.data ?? []))).toBe(hex(new Uint8Array(own.instruction.data ?? [])));
    expect(asked.instruction.accounts).toEqual(own.instruction.accounts);
    // What a wallet extension gives a page is one signature, over the pool's derivation message. The keys the pool's
    // SDK derives from it are the same keys: the same address, and the same order byte for byte.
    const signature = new Uint8Array(await signBytes(signer.keyPair.privateKey, ed25519DerivationMessage(bytes32(new Uint8Array(encode.encode(signer.address))))));
    const extension = LocalShieldedKeys.fromDerivationSeed({ solanaPublicKey: signer.address, derivationSeed: signature });
    expect(hex(extension.address().toBytes())).toBe(hex(maker.shieldedAddress().toBytes()));
    const through = await publicOrderInstruction(PROGRAM, signer.address, await derivedDepositKeys(extension)([orderHash(terms)]), order);
    expect(hex(new Uint8Array(through.instruction.data ?? []))).toBe(hex(new Uint8Array(own.instruction.data ?? [])));
    // A key that was not asked for beforehand is not made up.
    const other = { ...order, terms: { ...terms, nonce: 43n } };
    await expect(publicOrderInstruction(PROGRAM, signer.address, await derived([orderHash(terms)]), other)).rejects.toMatchObject({ code: 'NO_KEYS' });
  });
});

describe('a purchase', () => {
  const quote: Estimate = { quoted: true, out: 61_000_000_000_000n, fee: 60_000_000n, price: 32_786n, change: 0n, graduates: false };

  it('is one public order: its limit the estimate and the tolerance, good for so many slots, paid to the wallet\'s shielded address', async () => {
    const wallet = await walletOf(22);
    const mint = decode.decode(new Uint8Array(32).fill(72));
    const at = ledgerThat();
    const site = siteThat({ quote });
    const done = await buy(wallet, at.ledger, site, config, mint, 2_000_000_000n, { toleranceBps: 300, goodForSlots: 750n, ...quick });
    expect(site.asked).toEqual([`quote ${mint} buy 2000000000`]);
    // (An address is held against another by its bytes: the test runner takes any two addresses of the pool's SDK for equal.)
    expect({ ...done.terms, pay: hex(done.terms.pay.toBytes()) }).toEqual({ side: 'buy', limit: 33_770n, lastSlot: 5_750n, nonce: done.terms.nonce, pay: hex(wallet.shielded.toBytes()) });
    expect([done.lamports, done.estimate, done.slot]).toEqual([2_000_000_000n, quote, 700n]);
    expect(hex(done.orderHash)).toBe(hex(orderHash(done.terms)));
    expect(done.blinding.length === 32 && done.blinding[0] === 0).toBe(true);
    // One transaction with one instruction of the GHOST program: a deposit into the ring, for the engine's units.
    const [sent] = at.read();
    expect(at.sent.length).toBe(1);
    expect(sent?.map((i) => [i.program, i.data.slice(0, 2)])).toEqual([[PROGRAM, [2, 18]]]);
    expect(sent?.[0]?.accounts).toContain(wallet.address);
    expect(at.units()).toEqual([COMPUTE_UNITS.deposit]);
    // And it is the order the wallet would build for those terms and what it drew: nothing else went into it.
    const own = await publicOrderInstruction(PROGRAM, wallet.address, await wallet.depositKeys([done.orderHash]), {
      market: await marketAddress(PROGRAM, mint, config.service.viewingPublicKey.toBytes()), terms: done.terms, lamports: done.lamports, blinding: done.blinding, salt: new Uint8Array(16), viewTag: new Uint8Array(32),
    });
    expect(own.built.orderHash).toEqual(done.orderHash);
    // What it hands back as the order's note is the note that deposit makes: of SOL, of those lamports, with the
    // terms on it, for the hidden owner the instruction publishes.
    expect(hex(done.orderNote)).toBe(hex(depositNoteHash(ringElement(PROGRAM), SOL_ASSET, 2_000_000_000n, done.orderHash, own.built.ownerUtxoHash)));
    const market = await marketAddress(PROGRAM, mint, config.service.viewingPublicKey.toBytes());
    expect(hex(done.orderNote)).toBe(hex(publicOrderNote(PROGRAM, { market, terms: done.terms, lamports: done.lamports, blinding: done.blinding })));
    expect(() => publicOrderNote(PROGRAM, { market, terms: done.terms, lamports: 0n, blinding: done.blinding })).toThrow(RangeError);
    expect(() => publicOrderNote(PROGRAM, { market, terms: done.terms, lamports: done.lamports, blinding: new Uint8Array(32).fill(1) })).toThrow(RangeError);
  });

  it('sends nothing where this site gives no estimate, and nothing where the wallet does not hold what the order holds', async () => {
    const wallet = await walletOf(22);
    const mint = decode.decode(new Uint8Array(32).fill(72));
    const none = ledgerThat();
    await expect(buy(wallet, none.ledger, siteThat({ quote: { quoted: false, why: 'too_small' } }), config, mint, 1_000n, { toleranceBps: 300, goodForSlots: 750n, ...quick })).rejects.toMatchObject({ code: 'NOT_QUOTED', said: 'too_small' });
    const poor = ledgerThat({ lamports: 2_000_000_000n });
    await expect(buy(wallet, poor.ledger, siteThat({ quote }), config, mint, 2_000_000_000n, { toleranceBps: 300, goodForSlots: 750n, ...quick })).rejects.toMatchObject({ code: 'NOT_ENOUGH_SOL' });
    await expect(buy(wallet, none.ledger, siteThat({ quote }), config, mint, 2_000_000_000n, { toleranceBps: 300, goodForSlots: 0n, ...quick })).rejects.toMatchObject({ code: 'BAD_FORM' });
    expect([none.sent.length, poor.sent.length, wallet.signed()]).toEqual([0, 0, 0]);
  });
});

describe('a launch', () => {
  const form = { name: 'Ghost Cat', symbol: 'GCAT', link: '', bps: 300 } as const;
  const open = async (): Promise<Map<string, Uint8Array>> => new Map([[await poolConfigAddress(), poolConfig(true)]]);

  it('is three transactions its creator signs: the token, the market with its supply, the opening', async () => {
    const wallet = await walletOf(23);
    const at = ledgerThat({ accounts: await open() });
    const site = siteThat({ openings: [{ ready: true, instructions: [openingFor(wallet.address)] }] });
    const steps: string[] = [];
    const done = await launch(wallet, at.ledger, site, config, form, { ...quick, progress: (step: LaunchStep, state, signature) => steps.push(`${step} ${state}${signature ? ' signed' : ''}`) });
    expect(steps).toEqual(['token begun', 'token done signed', 'market begun', 'market done signed', 'address begun', 'address done', 'opening begun', 'opening done signed']);
    expect([at.sent.length, wallet.signed()]).toEqual([3, 3]);
    const [token, market, opening] = at.read();
    // The token: its account, the mint, the creator's token account, the whole supply, the pool's own account for it.
    expect(token?.map((i) => i.program)).toEqual([SYSTEM_PROGRAM, TOKEN_PROGRAM, ASSOCIATED, TOKEN_PROGRAM, POOL]);
    expect(token?.[4]?.data).toEqual([7]);
    expect(token?.[1]?.accounts[0]).toBe(done.mint);
    expect(token?.[4]?.accounts[5]).toBe(await poolAccountAddress(done.mint));
    // The market and its supply, both or neither: the creation, then the deposit of the two notes it names.
    expect(market?.map((i) => [i.program, i.data.slice(0, 2)])).toEqual([[PROGRAM, [4, 300 & 0xff]], [PROGRAM, [2, 18]]]);
    expect(market?.[0]?.accounts.slice(0, 3)).toEqual([done.market, wallet.address, done.mint]);
    expect(done.market).toBe((await marketAddress(PROGRAM, done.mint, config.service.viewingPublicKey.toBytes())).account);
    expect(new TextDecoder().decode(Uint8Array.from(market?.[0]?.data.slice(134) ?? []))).toBe('Ghost CatGCAT');
    // The opening: what the service handed out, sent as it is.
    expect(opening).toEqual([{ program: PROGRAM, data: [0x18, 0xc0, 0xff, 0xee], accounts: [decode.decode(new Uint8Array(32).fill(0xab)), wallet.address, wallet.address] }]);
    expect(at.units()).toEqual([COMPUTE_UNITS.mint + COMPUTE_UNITS.poolAccount, COMPUTE_UNITS.createMarket + COMPUTE_UNITS.deposit, COMPUTE_UNITS.opening]);
    expect(site.asked).toEqual(['register 198', `opening ${done.mint}`]);
    expect(done.registered).toBe(true);
    expect(done.signatures).toEqual({ token: getSignatureFromTransaction(at.sent[0] as Transaction), market: getSignatureFromTransaction(at.sent[1] as Transaction), opening: getSignatureFromTransaction(at.sent[2] as Transaction) });
    expect(done.mint).toBe(await launchMintAddress(wallet.address, new TextDecoder().decode(Uint8Array.from(token?.[0]?.data.slice(44, 76) ?? []))));
  });

  it('sends nothing where the pool does not let anybody add a token, where the pool is not there, where the wallet cannot pay, and for a form the program would refuse', async () => {
    const wallet = await walletOf(23);
    const site = siteThat();
    const closed = ledgerThat({ accounts: new Map([[await poolConfigAddress(), poolConfig(false)]]) });
    await expect(launch(wallet, closed.ledger, site, config, form, quick)).rejects.toMatchObject({ code: 'POOL_CLOSED_TO_NEW_TOKENS', step: 'token' });
    const nowhere = ledgerThat();
    await expect(launch(wallet, nowhere.ledger, site, config, form, quick)).rejects.toMatchObject({ code: 'NO_POOL' });
    const poor = ledgerThat({ accounts: await open(), lamports: 14_000_000n });
    await expect(launch(wallet, poor.ledger, site, config, form, quick)).rejects.toMatchObject({ code: 'NOT_ENOUGH_SOL' });
    await expect(launch(wallet, ledgerThat({ accounts: await open() }).ledger, site, config, { ...form, symbol: 'gcat' }, quick)).rejects.toMatchObject({ code: 'BAD_FORM' });
    expect([closed.sent.length, nowhere.sent.length, poor.sent.length, wallet.signed(), site.asked.length]).toEqual([0, 0, 0, 0, 0]);
    // What a launch costs: what its five accounts must hold, and its fees.
    expect(await launchCost(poor.ledger)).toBe(BigInt((128 * 5 + 82 + 165 + 165 + 48 + 1008) * 6_960) + 100_000n);
  });

  it('stops at the step that did not get through, and says which', async () => {
    const wallet = await walletOf(23);
    const site = siteThat({ openings: [{ ready: true, instructions: [openingFor(wallet.address)] }] });
    const at = ledgerThat({ accounts: await open(), ends: [null, '{"InstructionError":[1,{"Custom":7010}]}'] });
    const steps: string[] = [];
    await expect(launch(wallet, at.ledger, site, config, form, { ...quick, progress: (step, state) => steps.push(`${step} ${state}`) })).rejects.toMatchObject({ code: 'FAILED', step: 'market' });
    expect(steps).toEqual(['token begun', 'token done', 'market begun']);
    expect([at.sent.length, site.asked.length]).toEqual([2, 0]);
  });

  it('does not fail for an address the service did not take, and is taken up again from a mint that is there', async () => {
    const wallet = await walletOf(23);
    const mint = await launchMintAddress(wallet.address, 'b'.repeat(32));
    const ready = Uint8Array.from({ length: 82 }, () => 0);
    ready.set([1, 0, 0, 0, ...new Uint8Array(encode.encode(wallet.address))], 0);
    new DataView(ready.buffer).setBigUint64(36, SUPPLY, true);
    ready.set([6, 1], 44);
    const accounts = await open();
    accounts.set(mint, ready);
    accounts.set(await poolAccountAddress(mint), new Uint8Array(165));
    const at = ledgerThat({ accounts });
    const site = siteThat({ openings: [{ ready: true, instructions: [openingFor(wallet.address)] }], registers: new Error('the site is away') });
    const done = await launch(wallet, at.ledger, site, config, form, { ...quick, mint });
    // No transaction for the token: the mint is there, and the pool has its account for it.
    expect([done.mint, done.signatures.token, done.registered, at.sent.length]).toEqual([mint, '', false, 2]);
    expect(at.read().map((t) => t.map((i) => i.data[0]))).toEqual([[4, 2], [0x18]]);
    // A mint that is another creator's is not taken up.
    const other = await walletOf(24);
    await expect(launch(other, at.ledger, site, config, form, { ...quick, mint })).rejects.toMatchObject({ code: 'NOT_THIS_CREATORS_MINT' });
    expect(other.signed()).toBe(0);
  });
});

describe('the opening of a market', () => {
  it('is asked for again while the service has none yet, and sent when it has one', async () => {
    const wallet = await walletOf(25);
    const mint = decode.decode(new Uint8Array(32).fill(72));
    const at = ledgerThat();
    const site = siteThat({ openings: [{ ready: false, why: 'the_supply_is_not_there' }, { ready: false, why: 'the_supply_is_not_there' }, { ready: true, instructions: [openingFor(wallet.address)] }] });
    const waited: number[] = [];
    const landed = await openMarket(wallet, at.ledger, site, mint, { pollMs: 400, sleep: async (ms) => void waited.push(ms), openingWaitsMs: [5_000, 10_000, 20_000] });
    expect(site.asked).toEqual([`opening ${mint}`, `opening ${mint}`, `opening ${mint}`]);
    expect(waited.filter((ms) => ms > 400)).toEqual([5_000, 10_000]);
    expect([landed.slot, at.sent.length, at.units()[0]]).toEqual([700n, 1, COMPUTE_UNITS.opening]);
  });

  it('asks for a new one when the one it sent came too late, and gives up after as many tries as it was given', async () => {
    const wallet = await walletOf(25);
    const mint = decode.decode(new Uint8Array(32).fill(72));
    const ready: Opening = { ready: true, instructions: [openingFor(wallet.address)] };
    const once = ledgerThat({ ends: ['{"InstructionError":[0,{"Custom":7106}]}', null] });
    const site = siteThat({ openings: [ready] });
    expect((await openMarket(wallet, once.ledger, site, mint, { ...quick, openingWaitsMs: [1, 1] })).slot).toBe(701n);
    expect([once.sent.length, site.asked.length]).toEqual([2, 2]);
    const always = ledgerThat({ ends: ['late', 'late', 'late', 'late'] });
    await expect(openMarket(wallet, always.ledger, siteThat({ openings: [ready] }), mint, { ...quick, openingWaitsMs: [1, 1] })).rejects.toMatchObject({ code: 'FAILED', step: 'opening', said: 'late' });
    expect(always.sent.length).toBe(3);
    const never = ledgerThat();
    await expect(openMarket(wallet, never.ledger, siteThat(), mint, { ...quick, openingWaitsMs: [1] })).rejects.toMatchObject({ code: 'NOT_OPENED', said: 'the_supply_is_not_there' });
    expect(never.sent.length).toBe(0);
  });

  it('waits and asks again when this site says it was asked too often, and passes on any other trouble of the site', async () => {
    const wallet = await walletOf(25);
    const mint = decode.decode(new Uint8Array(32).fill(72));
    const ready: Opening = { ready: true, instructions: [openingFor(wallet.address)] };
    const at = ledgerThat();
    const waited: number[] = [];
    const site = siteThat({ openings: [new EngineUnavailable('RATE_LIMIT', 'Too many requests to the GHOST engine.'), ready] });
    expect((await openMarket(wallet, at.ledger, site, mint, { pollMs: 400, sleep: async (ms) => void waited.push(ms), openingWaitsMs: [5_000] })).slot).toBe(700n);
    expect([waited.filter((ms) => ms > 400), site.asked.length, at.sent.length]).toEqual([[20_000], 2, 1]);
    const away = siteThat({ openings: [new EngineUnavailable('ENGINE_UNAVAILABLE', 'The GHOST engine did not answer.')] });
    await expect(openMarket(wallet, at.ledger, away, mint, quick)).rejects.toMatchObject({ code: 'ENGINE_UNAVAILABLE' });
    expect([away.asked.length, at.sent.length]).toEqual([1, 1]);
  });

  it('signs nothing the service hands out that asks for another signature, nothing in more than one instruction, and nothing for a market that is open', async () => {
    const wallet = await walletOf(25);
    const stranger = (await walletOf(26)).address;
    const mint = decode.decode(new Uint8Array(32).fill(72));
    const at = ledgerThat();
    await expect(openMarket(wallet, at.ledger, siteThat({ openings: [{ ready: true, instructions: [openingFor(wallet.address, stranger)] }] }), mint, quick)).rejects.toThrow(RangeError);
    await expect(openMarket(wallet, at.ledger, siteThat({ openings: [{ ready: true, instructions: [openingFor(wallet.address), openingFor(wallet.address)] }] }), mint, quick)).rejects.toMatchObject({ code: 'NOT_OPENED' });
    await expect(openMarket(wallet, at.ledger, siteThat({ openings: [{ ready: false, why: 'the_market_is_open' }] }), mint, quick)).rejects.toMatchObject({ code: 'NOT_OPENED', said: 'the_market_is_open' });
    expect([at.sent.length, wallet.signed()]).toEqual([0, 0]);
  });
});

describe('a creator asking for her fees', () => {
  it('gives the service her shielded address first, and then asks', async () => {
    const wallet = await walletOf(27);
    const mint = decode.decode(new Uint8Array(32).fill(72));
    const site = siteThat();
    expect(await askForFees(wallet, site, mint)).toEqual({ registered: true, asked: 'queued' });
    expect(site.asked).toEqual(['register 198', `fees ${mint}`]);
    expect(await askForFees(wallet, siteThat({ registers: false }), mint)).toEqual({ registered: false, asked: 'queued' });
    expect(wallet.signed()).toBe(0);
  });
});

describe('a sale: an order made of a note the wallet holds', () => {
  const MINT = decode.decode(new Uint8Array(32).fill(71));
  /** The pool's first tree: the pool's SDK takes a note's place in no other for a note of that tree. */
  const TREE = getTreeAddress(0);
  const filled = (length: number, byte: number): Uint8Array => new Uint8Array(length).fill(byte);
  const quote: Estimate = { quoted: true, out: 380_000_000n, fee: 12_000_000n, price: 32_786n, change: 0n, graduates: false };
  /** The pool's record of the market's token, numbered 5, where the pool keeps it. */
  const withNumber = async (): Promise<Map<string, Uint8Array>> => new Map([[await poolNumberAddress(MINT), Uint8Array.of(5, 0, 0, 0, 0, 0, 0, 0, ...encode.encode(MINT), 5, 0, 0, 0, 0, 0, 0, 0)]]);
  /** A note of the market's token that wallet `n` holds, as a reading of the ledger hands one out. */
  const noteOf = (n: number, amount: bigint, more: Partial<PaidNote> = {}): PaidNote => {
    const keys = keypair(n);
    const input = ProofInputUtxo.fromKeypair(new Utxo({ owner: keys.shieldedAddress().signingPublicKey, asset: MINT, mint: Mint.fromRegistry(new AssetRegistry([[5n, MINT]]), MINT), amount, blinding: Uint8Array.of(0, ...filled(31, 9)) as never, ringProgramId: PROGRAM }), keys);
    return { asset: MINT, amount, ring: PROGRAM, signature: 'theFill', slot: 1_000n, leaf: 0n, hash: hex(input.hash()), nullifier: hex(input.nullifier()), spent: false, input, ...more };
  };
  /** In place of an indexer: the note's place as if the tree held it alone. */
  const meansThat = (told: { noPlace?: boolean; noProof?: boolean } = {}): SpendMeans & { asked: { places: number } } => {
    const asked = { places: 0 };
    return {
      asked,
      async proofs(note) {
        asked.places += 1;
        if (told.noPlace) throw new Error('the indexer is away');
        return spendProof(TREE, [note.hash], note, 3, emptyNullifierRoot());
      },
    };
  };
  const options = { toleranceBps: 300, goodForSlots: 750n, ...quick };

  it('is one transaction of the engine that the wallet states, signs the digest of, has proved and pays for: the site is asked what it would get, and told the wallet\'s address', async () => {
    const wallet = await walletOf(31);
    const note = noteOf(31, 1_000_000n);
    const l = ledgerThat({ accounts: await withNumber() });
    const site = siteThat({ quote });
    const means = meansThat();
    const sold = await sell(wallet, l.ledger, site, config, MINT, note, 400_000n, options, means);
    // The site was asked what the tokens would get, and then given the address the service has to know to read the order.
    expect(site.asked).toEqual([`quote ${MINT} sell 400000`, 'register 198']);
    expect([sold.terms.side, sold.terms.limit, sold.terms.lastSlot, hex(sold.terms.pay.toBytes()), sold.amount, sold.rest, sold.estimate]).toEqual(['sell', limitWithTolerance('sell', 32_786n, 300), 5_750n, hex(wallet.shielded.toBytes()), 400_000n, 600_000n, quote]);
    expect(hex(sold.orderHash)).toBe(hex(orderHash(sold.terms)));
    // The note's place was asked for once, and the wallet had one proof made: of a transaction whose owner signs inside the proof.
    expect([means.asked, wallet.proved()]).toEqual([{ places: 1 }, ['transferAnonymousRingEddsa']]);
    // The wallet signed one digest of 32 bytes, and one transaction.
    expect([wallet.messages(), wallet.signed()]).toEqual([[32], 1]);
    // One transaction with one instruction: the engine's, for a wallet's own notes, with the pool's transact behind it.
    const sent = l.read();
    expect([sent.length, sent[0]?.length, sent[0]?.[0]?.program, sent[0]?.[0]?.data.slice(0, 2), sent[0]?.[0]?.accounts[0], sent[0]?.[0]?.accounts.length]).toEqual([1, 1, PROGRAM, [3, 19], wallet.address, 7]);
    expect(l.units()).toEqual([COMPUTE_UNITS.ownNotes]);
    const transact = readTransact(Uint8Array.from(sent[0]?.[0]?.data ?? []).subarray(1), []);
    // It spends the note and makes two: the order's and the rest. The proof stands where the proof goes.
    expect([transact?.nullifiers.map(hex), transact?.outputs.length]).toEqual([[note.nullifier], 2]);
    // The two notes are the ones this wallet makes of that note for those terms, with the seed the sale hands back:
    // the order's, which is the market's and pays this wallet, and the rest, which is this wallet's.
    const terms = { side: 'sell' as const, limit: limitWithTolerance('sell', 32_786n, 300), lastSlot: 5_750n, nonce: sold.terms.nonce, pay: wallet.shielded };
    const again = noteOrderOutputs({ program: PROGRAM, payer: wallet.address, spent: note.input, number: 5n, maker: wallet.shielded, market: await marketAddress(PROGRAM, MINT, config.service.viewingPublicKey.toBytes()), terms, amount: 400_000n, seed: sold.seed, tags: [filled(32, 0), filled(32, 0)], expiryUnixTs: 0n });
    expect(transact?.outputs.map((output) => hex(output.hash))).toEqual(again.made.map((made) => hex(made.hash(0))));
    expect([sold.seed.length, hex(sold.orderHash)]).toEqual([32, hex(orderHash(terms))]);
    // What it hands back as the order's note is the first of the two: the market's, which the instruction publishes first.
    expect([hex(sold.orderNote), again.made.length]).toEqual([hex(transact?.outputs[0]?.hash ?? new Uint8Array()), 2]);
    expect(Buffer.from(sent[0]?.[0]?.data ?? []).includes(Buffer.from(filled(32, 0xa1)))).toBe(true);
    // A note that is sold whole makes one note, and nothing comes back.
    const whole = ledgerThat({ accounts: await withNumber() });
    const all = await sell(await walletOf(31), whole.ledger, siteThat({ quote }), config, MINT, note, 1_000_000n, options, meansThat());
    expect([all.rest, readTransact(Uint8Array.from(whole.read()[0]?.[0]?.data ?? []).subarray(1), [])?.outputs.length]).toEqual([0n, 1]);
  });

  it('is refused before anything is asked: a wallet that cannot spend, a note that is not the market\'s or was spent, an amount the note does not hold', async () => {
    const wallet = await walletOf(31);
    const note = noteOf(31, 1_000_000n);
    const l = ledgerThat({ accounts: await withNumber() });
    const site = siteThat({ quote });
    const means = meansThat();
    const { keys: _keys, ...noKeys } = wallet;
    const { signMessage: _sign, ...noSigning } = wallet;
    const { prove: _prove, ...noProving } = wallet;
    for (const lacking of [noKeys, noSigning, noProving]) await expect(sell(lacking as EngineWallet, l.ledger, site, config, MINT, note, 1n, options, means)).rejects.toMatchObject({ code: 'NO_KEYS', step: 'order' });
    const bad: [PaidNote, bigint, typeof options & { takenForSeconds?: number }][] = [
      [noteOf(31, 1_000_000n, { asset: PROGRAM }), 1n, options],
      [noteOf(31, 1_000_000n, { ring: MINT }), 1n, options],
      [{ ...noteOf(31, 1_000_000n), ring: undefined } as never, 1n, options],
      [noteOf(31, 1_000_000n, { spent: true }), 1n, options],
      [note, 0n, options],
      [note, -1n, options],
      [note, 1_000_001n, options],
      [note, 1n, { ...options, goodForSlots: 0n }],
      [note, 1n, { ...options, takenForSeconds: 29 }],
      [note, 1n, { ...options, takenForSeconds: 86_401 }],
      [note, 1n, { ...options, takenForSeconds: 1.5 }],
    ];
    for (const [which, amount, how] of bad) await expect(sell(wallet, l.ledger, site, config, MINT, which, amount, how, means)).rejects.toMatchObject({ code: 'BAD_FORM', step: 'order' });
    expect([site.asked, means.asked, l.sent.length, wallet.signed(), wallet.messages(), wallet.proved()]).toEqual([[], { places: 0 }, 0, 0, [], []]);
  });

  it('stops where this site has no price, the wallet has no lamports for the fees, the service does not take the address, or the pool has not taken the token in', async () => {
    const note = noteOf(31, 1_000_000n);
    const tries: [Parameters<typeof ledgerThat>[0], Parameters<typeof siteThat>[0], string, string[]][] = [
      [{ accounts: await withNumber() }, {}, 'NOT_QUOTED', [`quote ${MINT} sell 400000`]],
      [{ accounts: await withNumber(), lamports: 19_999n }, { quote }, 'NOT_ENOUGH_SOL', [`quote ${MINT} sell 400000`]],
      [{ accounts: await withNumber() }, { quote, registers: false }, 'NOT_REGISTERED', [`quote ${MINT} sell 400000`, 'register 198']],
      [{}, { quote }, 'NO_POOL', [`quote ${MINT} sell 400000`, 'register 198']],
    ];
    for (const [ledger, said, code, asked] of tries) {
      const wallet = await walletOf(31);
      const l = ledgerThat(ledger);
      const site = siteThat(said);
      const means = meansThat();
      await expect(sell(wallet, l.ledger, site, config, MINT, note, 400_000n, options, means), code).rejects.toMatchObject({ code, step: 'order' });
      expect([site.asked, means.asked, l.sent.length, wallet.signed(), wallet.messages(), wallet.proved()], code).toEqual([asked, { places: 0 }, 0, 0, [], []]);
    }
  });

  it('says so and sends nothing where the note\'s place or the proof cannot be had', async () => {
    const note = noteOf(31, 1_000_000n);
    for (const [told, said, signedDigests] of [[{ noPlace: true }, 'the indexer is away', 0], [{ noProof: true }, 'the prover is away', 1]] as const) {
      const wallet = await walletOf(31, told);
      const l = ledgerThat({ accounts: await withNumber() });
      const means = meansThat(told);
      await expect(sell(wallet, l.ledger, siteThat({ quote }), config, MINT, note, 400_000n, options, means)).rejects.toMatchObject({ code: 'NOT_PROVED', step: 'order', said });
      // Nothing went to the ledger and no transaction was signed. The digest is signed before the proof is asked for: it is part of what is proved.
      expect([l.sent.length, wallet.signed(), wallet.messages().length]).toEqual([0, 0, signedDigests]);
    }
  });
});

describe('lamports out of the pool: a note of SOL the wallet holds', () => {
  const MINT = decode.decode(new Uint8Array(32).fill(71));
  const TREE = getTreeAddress(0);
  /** An address somebody may hold: 32 bytes of one value. */
  const TO = decode.decode(new Uint8Array(32).fill(0x60));
  const filled = (length: number, byte: number): Uint8Array => new Uint8Array(length).fill(byte);
  /** A note of SOL in the engine's ring that wallet `n` holds, as a reading of the ledger hands one out. */
  const noteOf = (n: number, amount: bigint, more: Partial<PaidNote> = {}): PaidNote => {
    const keys = keypair(n);
    const input = ProofInputUtxo.fromKeypair(new Utxo({ owner: keys.shieldedAddress().signingPublicKey, asset: SOL_MINT, mint: Mint.fromRegistry(new AssetRegistry([]), SOL_MINT), amount, blinding: Uint8Array.of(0, ...filled(31, 9)) as never, ringProgramId: PROGRAM }), keys);
    return { asset: SOL_MINT as Address, amount, ring: PROGRAM, signature: 'theFill', slot: 1_000n, leaf: 0n, hash: hex(input.hash()), nullifier: hex(input.nullifier()), spent: false, input, ...more };
  };
  const meansThat = (told: { noPlace?: boolean; noProof?: boolean } = {}): SpendMeans & { asked: { places: number } } => {
    const asked = { places: 0 };
    return {
      asked,
      async proofs(note) {
        asked.places += 1;
        if (told.noPlace) throw new Error('the indexer is away');
        return spendProof(TREE, [note.hash], note, 3, emptyNullifierRoot());
      },
    };
  };

  it('is one transaction of the engine that the wallet states, signs the digest of, has proved and pays for: it names the lamports and the address, and nobody else is asked anything', async () => {
    const wallet = await walletOf(31);
    const note = noteOf(31, 1_000_000_000n);
    const l = ledgerThat();
    const means = meansThat();
    const began = Math.floor(Date.now() / 1000);
    const out = await takeOut(wallet, l.ledger, config, note, 400_000_000n, TO, quick, means);
    expect([out.lamports, out.to, out.rest, out.seed.length, out.slot]).toEqual([400_000_000n, TO, 600_000_000n, 32, 700n]);
    // The note's place was asked for once, and the wallet had one proof made: of a transaction whose owner signs inside the proof.
    expect([means.asked, wallet.proved()]).toEqual([{ places: 1 }, ['transferAnonymousRingEddsa']]);
    // The wallet signed one digest of 32 bytes, and one transaction.
    expect([wallet.messages(), wallet.signed()]).toEqual([[32], 1]);
    // One transaction with one instruction: the engine's, for a wallet's own notes, with the pool's transact behind
    // it. After the seven accounts of an order made of a note stand the pool's account of lamports and the address.
    const sent = l.read();
    expect([sent.length, sent[0]?.length, sent[0]?.[0]?.program, sent[0]?.[0]?.data.slice(0, 2), sent[0]?.[0]?.accounts[0], sent[0]?.[0]?.accounts.length, sent[0]?.[0]?.accounts[8]]).toEqual([1, 1, PROGRAM, [3, 19], wallet.address, 9, TO]);
    expect([l.units(), COMPUTE_UNITS.exit]).toEqual([[320_000], 320_000]);
    // It spends the note and makes one: the rest, which is this wallet's again. With the seed that is handed back
    // the wallet makes that note again, and its commitment is the one the instruction publishes.
    const transact = readTransact(Uint8Array.from(sent[0]?.[0]?.data ?? []).subarray(1), []);
    expect([transact?.nullifiers.map(hex), transact?.outputs.length]).toEqual([[note.nullifier], 1]);
    const again = noteExitOutputs({ program: PROGRAM, payer: wallet.address, spent: note.input, owner: wallet.shielded, to: TO, lamports: 400_000_000n, seed: out.seed, tag: filled(32, 0), expiryUnixTs: 0n });
    expect(transact?.outputs.map((output) => hex(output.hash))).toEqual(again.made.map((made) => hex(made.hash(0))));
    expect(Buffer.from(sent[0]?.[0]?.data ?? []).includes(Buffer.from(filled(32, 0xa1)))).toBe(true);
    // The pool is to take it within the ten minutes a taking out is good for where nothing else is said.
    const noProof = { a: filled(32, 0), b: filled(128, 0), c: filled(32, 0), commitment: filled(32, 0), commitmentPok: filled(32, 0) } as never;
    const by = wallet.stated()[0]?.withProof(noProof).expiryUnixTs ?? 0n;
    expect([by >= BigInt(began + 600), by <= BigInt(Math.floor(Date.now() / 1000) + 600)]).toEqual([true, true]);
    // The rest is published under a tag that was drawn. And what the wallet signed is the digest of a transaction
    // that pays these lamports to this address: stated again here, from what the instruction publishes and with
    // the address that was asked for, the transaction has the digest the wallet was handed.
    const tag = transact?.outputs[0]?.tag ?? filled(32, 0);
    expect(hex(tag)).not.toBe(hex(filled(32, 0)));
    const restated = noteExitInputs(
      { program: PROGRAM, payer: wallet.address, spent: note.input, owner: wallet.shielded, to: TO, lamports: 400_000_000n, seed: out.seed, tag, expiryUnixTs: by },
      again,
      { key: X25519PublicKey.fromBytes((transact?.viewingKey ?? filled(32, 0)) as never), salt: transact?.salt ?? filled(16, 0), bodies: (transact?.outputs ?? []).map((output) => output.data ?? new Uint8Array()) },
    );
    expect(wallet.digests().map(hex)).toEqual([hex(restated.messageHash())]);
    // A note that leaves whole makes none, and the address may be the wallet's own. Told for how long it is good,
    // the flow tells the pool that time.
    const whole = ledgerThat();
    const second = await walletOf(31);
    const then = Math.floor(Date.now() / 1000);
    const all = await takeOut(second, whole.ledger, config, note, 1_000_000_000n, wallet.address, { ...quick, takenForSeconds: 120 }, meansThat());
    const sooner = second.stated()[0]?.withProof(noProof).expiryUnixTs ?? 0n;
    expect([sooner >= BigInt(then + 120), sooner <= BigInt(Math.floor(Date.now() / 1000) + 120)]).toEqual([true, true]);
    expect([all.rest, all.to, whole.read()[0]?.[0]?.accounts[8], readTransact(Uint8Array.from(whole.read()[0]?.[0]?.data ?? []).subarray(1), [])?.outputs.length]).toEqual([0n, wallet.address, wallet.address, 0]);
  });

  it('is refused before anything is asked: a wallet that cannot spend, a note that is not of SOL in the engine\'s ring or was spent, lamports the note does not hold, and what is no address', async () => {
    const wallet = await walletOf(31);
    const note = noteOf(31, 1_000_000_000n);
    const l = ledgerThat();
    const means = meansThat();
    const { keys: _keys, ...noKeys } = wallet;
    const { signMessage: _sign, ...noSigning } = wallet;
    const { prove: _prove, ...noProving } = wallet;
    for (const lacking of [noKeys, noSigning, noProving]) await expect(takeOut(lacking as EngineWallet, l.ledger, config, note, 1n, TO, quick, means)).rejects.toMatchObject({ code: 'NO_KEYS', step: 'exit' });
    const bad: [PaidNote, bigint, Address, { takenForSeconds?: number }][] = [
      [noteOf(31, 1_000_000_000n, { asset: MINT }), 1n, TO, {}],
      [noteOf(31, 1_000_000_000n, { ring: MINT }), 1n, TO, {}],
      [{ ...noteOf(31, 1_000_000_000n), ring: undefined } as never, 1n, TO, {}],
      [noteOf(31, 1_000_000_000n, { spent: true }), 1n, TO, {}],
      [note, 0n, TO, {}],
      [note, -1n, TO, {}],
      [note, 1_000_000_001n, TO, {}],
      [note, 1n, 'not an address' as Address, {}],
      [note, 1n, '' as Address, {}],
      [note, 1n, TO, { takenForSeconds: 29 }],
      [note, 1n, TO, { takenForSeconds: 86_401 }],
      [note, 1n, TO, { takenForSeconds: 1.5 }],
    ];
    for (const [which, lamports, to, how] of bad) await expect(takeOut(wallet, l.ledger, config, which, lamports, to, { ...quick, ...how }, means)).rejects.toMatchObject({ code: 'BAD_FORM', step: 'exit' });
    expect([means.asked, l.sent.length, wallet.signed(), wallet.messages(), wallet.proved()]).toEqual([{ places: 0 }, 0, 0, [], []]);
  });

  it('stops where an address that holds nothing would get less than the ledger wants an account to hold, and where the wallet has no lamports for the fees', async () => {
    const note = noteOf(31, 1_000_000_000n);
    const empty = new Map([[TO as string, 0n]]);
    // The ledger of these tests wants 890880 lamports in an account without data.
    const tries: [Parameters<typeof ledgerThat>[0], bigint, Address | null, string | null][] = [
      [{ holds: empty }, 890_879n, TO, 'BAD_FORM'],
      [{ holds: empty }, 890_880n, TO, null],
      // An address that holds something takes any amount, and so does the wallet's own.
      [{ holds: new Map([[TO as string, 1n]]) }, 1n, TO, null],
      [{}, 1n, null, null],
      [{ lamports: 19_999n }, 400_000_000n, null, 'NOT_ENOUGH_SOL'],
      // A wallet that holds nothing is told that it cannot pay the fees, whatever it takes out for itself: its own
      // address is never asked how much it has to get.
      [{ lamports: 0n }, 1n, null, 'NOT_ENOUGH_SOL'],
    ];
    for (const [ledger, lamports, to, code] of tries) {
      const wallet = await walletOf(31);
      const l = ledgerThat(ledger);
      const means = meansThat();
      const going = takeOut(wallet, l.ledger, config, note, lamports, to ?? wallet.address, quick, means);
      if (code === null) {
        expect((await going).lamports, String(lamports)).toBe(lamports);
        expect(l.sent.length, String(lamports)).toBe(1);
      } else {
        await expect(going, code).rejects.toMatchObject({ code, step: 'exit' });
        expect([means.asked, l.sent.length, wallet.signed(), wallet.messages(), wallet.proved()], code).toEqual([{ places: 0 }, 0, 0, [], []]);
      }
    }
    await expect(takeOut(await walletOf(31), ledgerThat({ holds: empty }).ledger, config, note, 1n, TO, quick, meansThat())).rejects.toThrow('890880');
  });

  it('says so and sends nothing where the note\'s place or the proof cannot be had, or the node does not take the transaction', async () => {
    const note = noteOf(31, 1_000_000_000n);
    for (const [told, said, signedDigests] of [[{ noPlace: true }, 'the indexer is away', 0], [{ noProof: true }, 'the prover is away', 1]] as const) {
      const wallet = await walletOf(31, told);
      const l = ledgerThat();
      await expect(takeOut(wallet, l.ledger, config, note, 400_000_000n, TO, quick, meansThat(told))).rejects.toMatchObject({ code: 'NOT_PROVED', step: 'exit', said });
      expect([l.sent.length, wallet.signed(), wallet.messages().length]).toEqual([0, 0, signedDigests]);
    }
    const l = ledgerThat({ refuse: 'the pool failed it' });
    await expect(takeOut(await walletOf(31), l.ledger, config, note, 400_000_000n, TO, quick, meansThat())).rejects.toMatchObject({ code: 'NOT_SENT', step: 'exit', said: 'the pool failed it' });
    expect(l.sent.length).toBe(0);
  });
});

describe('a purchase from inside the pool: an order to buy, made of a note of SOL the wallet holds', () => {
  const MINT = decode.decode(new Uint8Array(32).fill(71));
  const TREE = getTreeAddress(0);
  const filled = (length: number, byte: number): Uint8Array => new Uint8Array(length).fill(byte);
  const quote: Estimate = { quoted: true, out: 12_000_000_000n, fee: 16_000_000n, price: 32_786n, change: 0n, graduates: false };
  /** A note of SOL in the engine's ring that wallet `n` holds, as a reading of the ledger hands one out. */
  const noteOf = (n: number, amount: bigint, more: Partial<PaidNote> = {}): PaidNote => {
    const keys = keypair(n);
    const input = ProofInputUtxo.fromKeypair(new Utxo({ owner: keys.shieldedAddress().signingPublicKey, asset: SOL_MINT, mint: Mint.fromRegistry(new AssetRegistry([]), SOL_MINT), amount, blinding: Uint8Array.of(0, ...filled(31, 9)) as never, ringProgramId: PROGRAM }), keys);
    return { asset: SOL_MINT as Address, amount, ring: PROGRAM, signature: 'theFill', slot: 1_000n, leaf: 0n, hash: hex(input.hash()), nullifier: hex(input.nullifier()), spent: false, input, ...more };
  };
  const meansThat = (told: { noPlace?: boolean; noProof?: boolean } = {}): SpendMeans & { asked: { places: number } } => {
    const asked = { places: 0 };
    return {
      asked,
      async proofs(note) {
        asked.places += 1;
        if (told.noPlace) throw new Error('the indexer is away');
        return spendProof(TREE, [note.hash], note, 3, emptyNullifierRoot());
      },
    };
  };
  const options = { toleranceBps: 300, goodForSlots: 750n, ...quick };

  it('is one transaction of the engine that the wallet states, signs the digest of, has proved and pays for: the site is asked what the lamports would buy, and told the wallet\'s address', async () => {
    const wallet = await walletOf(31);
    const note = noteOf(31, 1_000_000_000n);
    const l = ledgerThat();
    const site = siteThat({ quote });
    const means = meansThat();
    const bought = await buyWithNote(wallet, l.ledger, site, config, MINT, note, 400_000_000n, options, means);
    expect(site.asked).toEqual([`quote ${MINT} buy 400000000`, 'register 198']);
    const terms = { side: 'buy' as const, limit: limitWithTolerance('buy', 32_786n, 300), lastSlot: 5_750n, nonce: bought.terms.nonce, pay: wallet.shielded };
    expect([bought.terms.side, bought.terms.limit, bought.terms.lastSlot, hex(bought.terms.pay.toBytes()), bought.lamports, bought.rest, bought.estimate, hex(bought.orderHash)]).toEqual(['buy', terms.limit, 5_750n, hex(wallet.shielded.toBytes()), 400_000_000n, 600_000_000n, quote, hex(orderHash(terms))]);
    // The limit of a purchase is above the estimate, never below it.
    expect(terms.limit).toBeGreaterThan(32_786n);
    expect([means.asked, wallet.proved(), wallet.messages(), wallet.signed()]).toEqual([{ places: 1 }, ['transferAnonymousRingEddsa'], [32], 1]);
    // One transaction with one instruction: the engine's, for a wallet's own notes. Seven accounts: no lamport of it
    // moves in the open, so neither the pool's account of lamports nor any address is named.
    const sent = l.read();
    expect([sent.length, sent[0]?.length, sent[0]?.[0]?.program, sent[0]?.[0]?.data.slice(0, 2), sent[0]?.[0]?.accounts[0], sent[0]?.[0]?.accounts.length]).toEqual([1, 1, PROGRAM, [3, 19], wallet.address, 7]);
    expect([l.units(), COMPUTE_UNITS.ownNotes]).toEqual([[280_000], 280_000]);
    // It spends the note and makes two: the order's, which is the market's, of SOL, with the terms on it, and the
    // rest, which is this wallet's. With the seed that is handed back the wallet makes both again.
    const transact = readTransact(Uint8Array.from(sent[0]?.[0]?.data ?? []).subarray(1), []);
    expect([transact?.nullifiers.map(hex), transact?.outputs.length]).toEqual([[note.nullifier], 2]);
    const market = await marketAddress(PROGRAM, MINT, config.service.viewingPublicKey.toBytes());
    const again = noteOrderOutputs({ program: PROGRAM, payer: wallet.address, spent: note.input, maker: wallet.shielded, market, terms, amount: 400_000_000n, seed: bought.seed, tags: [filled(32, 0), filled(32, 0)], expiryUnixTs: 0n });
    expect(transact?.outputs.map((output) => hex(output.hash))).toEqual(again.made.map((made) => hex(made.hash(0))));
    expect(again.made.map((made) => [made.asset, made.amount, hex(made.ownerAddress?.toBytes() ?? new Uint8Array())])).toEqual([[SOL_MINT, 400_000_000n, hex(market.shielded.toBytes())], [SOL_MINT, 600_000_000n, hex(wallet.shielded.toBytes())]]);
    // What it hands back as the order's note is the first of the two.
    expect([bought.seed.length, hex(bought.orderNote)]).toEqual([32, hex(transact?.outputs[0]?.hash ?? new Uint8Array())]);
    // The pool is to take it within ten minutes where nothing else is said, and within the time it is told.
    const noProof = { a: filled(32, 0), b: filled(128, 0), c: filled(32, 0), commitment: filled(32, 0), commitmentPok: filled(32, 0) } as never;
    const now = (): bigint => BigInt(Math.floor(Date.now() / 1000));
    const by = wallet.stated()[0]?.withProof(noProof).expiryUnixTs ?? 0n;
    expect([by >= now() - 60n + 600n, by <= now() + 600n]).toEqual([true, true]);
    // A note that is spent whole makes one note, and nothing comes back.
    const whole = ledgerThat();
    const second = await walletOf(31);
    const all = await buyWithNote(second, whole.ledger, siteThat({ quote }), config, MINT, note, 1_000_000_000n, { ...options, takenForSeconds: 120 }, meansThat());
    expect([all.rest, all.lamports, readTransact(Uint8Array.from(whole.read()[0]?.[0]?.data ?? []).subarray(1), [])?.outputs.length]).toEqual([0n, 1_000_000_000n, 1]);
    const sooner = second.stated()[0]?.withProof(noProof).expiryUnixTs ?? 0n;
    expect([sooner >= now() - 60n + 120n, sooner <= now() + 120n]).toEqual([true, true]);
  });

  it('is refused before anything is asked: a wallet that cannot spend, a note that is not of SOL in the engine\'s ring or was spent, lamports the note does not hold', async () => {
    const wallet = await walletOf(31);
    const note = noteOf(31, 1_000_000_000n);
    const l = ledgerThat();
    const site = siteThat({ quote });
    const means = meansThat();
    const { keys: _keys, ...noKeys } = wallet;
    const { signMessage: _sign, ...noSigning } = wallet;
    const { prove: _prove, ...noProving } = wallet;
    for (const lacking of [noKeys, noSigning, noProving]) await expect(buyWithNote(lacking as EngineWallet, l.ledger, site, config, MINT, note, 1n, options, means)).rejects.toMatchObject({ code: 'NO_KEYS', step: 'order' });
    const bad: [PaidNote, bigint, typeof options & { takenForSeconds?: number }][] = [
      [noteOf(31, 1_000_000_000n, { asset: MINT }), 1n, options],
      [noteOf(31, 1_000_000_000n, { ring: MINT }), 1n, options],
      [{ ...noteOf(31, 1_000_000_000n), ring: undefined } as never, 1n, options],
      [noteOf(31, 1_000_000_000n, { spent: true }), 1n, options],
      [note, 0n, options],
      [note, -1n, options],
      [note, 1_000_000_001n, options],
      [note, 1n, { ...options, goodForSlots: 0n }],
      [note, 1n, { ...options, goodForSlots: 1_000_001n }],
      [note, 1n, { ...options, takenForSeconds: 29 }],
      [note, 1n, { ...options, takenForSeconds: 86_401 }],
      [note, 1n, { ...options, takenForSeconds: 1.5 }],
    ];
    for (const [which, lamports, how] of bad) await expect(buyWithNote(wallet, l.ledger, site, config, MINT, which, lamports, how, means)).rejects.toMatchObject({ code: 'BAD_FORM', step: 'order' });
    expect([site.asked, means.asked, l.sent.length, wallet.signed(), wallet.messages(), wallet.proved()]).toEqual([[], { places: 0 }, 0, 0, [], []]);
  });

  it('stops where this site has no price, the wallet has no lamports for the fees or the service does not take the address, and says so and sends nothing where the note\'s place or the proof cannot be had', async () => {
    const note = noteOf(31, 1_000_000_000n);
    const tries: [Parameters<typeof ledgerThat>[0], Parameters<typeof siteThat>[0], string, string[]][] = [
      [{}, {}, 'NOT_QUOTED', [`quote ${MINT} buy 400000000`]],
      [{ lamports: 19_999n }, { quote }, 'NOT_ENOUGH_SOL', [`quote ${MINT} buy 400000000`]],
      [{}, { quote, registers: false }, 'NOT_REGISTERED', [`quote ${MINT} buy 400000000`, 'register 198']],
    ];
    for (const [ledger, said, code, asked] of tries) {
      const wallet = await walletOf(31);
      const l = ledgerThat(ledger);
      const site = siteThat(said);
      const means = meansThat();
      await expect(buyWithNote(wallet, l.ledger, site, config, MINT, note, 400_000_000n, options, means), code).rejects.toMatchObject({ code, step: 'order' });
      expect([site.asked, means.asked, l.sent.length, wallet.signed(), wallet.messages(), wallet.proved()], code).toEqual([asked, { places: 0 }, 0, 0, [], []]);
    }
    // The fees are all the wallet has to hold in the open: the order is paid from the note.
    const poor = ledgerThat({ lamports: 20_000n });
    expect((await buyWithNote(await walletOf(31), poor.ledger, siteThat({ quote }), config, MINT, note, 400_000_000n, options, meansThat())).lamports).toBe(400_000_000n);
    for (const [told, said, signedDigests] of [[{ noPlace: true }, 'the indexer is away', 0], [{ noProof: true }, 'the prover is away', 1]] as const) {
      const wallet = await walletOf(31, told);
      const l = ledgerThat();
      await expect(buyWithNote(wallet, l.ledger, siteThat({ quote }), config, MINT, note, 400_000_000n, options, meansThat(told))).rejects.toMatchObject({ code: 'NOT_PROVED', step: 'order', said });
      expect([l.sent.length, wallet.signed(), wallet.messages().length]).toEqual([0, 0, signedDigests]);
    }
    const refused = ledgerThat({ refuse: 'the pool failed it' });
    await expect(buyWithNote(await walletOf(31), refused.ledger, siteThat({ quote }), config, MINT, note, 400_000_000n, options, meansThat())).rejects.toMatchObject({ code: 'NOT_SENT', step: 'order', said: 'the pool failed it' });
    expect(refused.sent.length).toBe(0);
  });
});

describe('what a market paid a wallet: reading the market\'s history', () => {
  const MINT = decode.decode(new Uint8Array(32).fill(71));
  /** The pool's record of a token it took in: what it is, the mint, and the number the pool gave it. */
  const record = (mint: Address, number: bigint): Uint8Array => Uint8Array.of(5, 0, 0, 0, 0, 0, 0, 0, ...encode.encode(mint), ...Array.from({ length: 8 }, (_, i) => Number((number >> BigInt(8 * i)) & 0xffn)));
  /** A history of so many transactions, the newest first: the newest landed in the highest slot. */
  const history = (count: number, failed: readonly number[] = []): { signature: string; slot: bigint; failed: boolean }[] =>
    Array.from({ length: count }, (_, i) => ({ signature: `sig${String(count - i).padStart(3, '0')}`, slot: 1_000n + BigInt(count - i), failed: failed.includes(count - i) }));
  const withNumber = async (number = 5n): Promise<Map<string, Uint8Array>> => new Map([[await poolNumberAddress(MINT), record(MINT, number)]]);

  it('reads the pool\'s number for a token from the pool\'s own record, and takes nothing else for one', () => {
    expect(readPoolNumber(record(MINT, 5n), MINT)).toBe(5n);
    expect(readPoolNumber(record(MINT, 2n), MINT)).toBe(2n);
    // A record of another mint, the number of SOL or none, and bytes that are no record.
    expect(readPoolNumber(record(PROGRAM, 5n), MINT)).toBeNull();
    expect(readPoolNumber(record(MINT, 1n), MINT)).toBeNull();
    expect(readPoolNumber(record(MINT, 0n), MINT)).toBeNull();
    expect(readPoolNumber(record(MINT, 5n).subarray(0, 47), MINT)).toBeNull();
    expect(readPoolNumber(Uint8Array.of(6, ...record(MINT, 5n).subarray(1)), MINT)).toBeNull();
    expect(readPoolNumber(new Uint8Array(), MINT)).toBeNull();
  });

  it('asks for the market\'s history a page at a time, the newest first, and reads each transaction, the oldest first', async () => {
    const wallet = await walletOf(21);
    const l = ledgerThat({ accounts: await withNumber(), history: history(13) });
    const got = await paid(wallet, l.ledger, config, MINT);
    const market = (await marketAddress(PROGRAM, MINT, config.service.viewingPublicKey.toBytes())).account;
    // Two pages: ten, then the three that are left. The second begins after the last of the first.
    expect(l.pages).toEqual([`${market} ${HISTORY_PAGE} -`, `${market} ${HISTORY_PAGE} sig004`]);
    expect(l.fetched).toEqual(Array.from({ length: 13 }, (_, i) => `sig${String(i + 1).padStart(3, '0')}`));
    expect([got.transactions, got.tried, got.notes.length, got.tokens, got.lamports, got.number, got.more]).toEqual([13, 0, 0, 0n, 0n, 5n, false]);
    expect(wallet.signed()).toBe(0);
    expect(l.sent.length).toBe(0);
  });

  it('reads no further back than it is told: so many pages, and says that it stopped there', async () => {
    const wallet = await walletOf(21);
    const l = ledgerThat({ accounts: await withNumber(), history: history(25) });
    const two = await paid(wallet, l.ledger, config, MINT, { pages: 2 });
    expect([two.transactions, two.more, l.pages.length]).toEqual([20, true, 2]);
    expect(l.fetched[0]).toBe('sig006');
    const l3 = ledgerThat({ accounts: await withNumber(), history: history(25) });
    const three = await paid(wallet, l3.ledger, config, MINT, { pages: 3 });
    expect([three.transactions, three.more, l3.pages.length]).toEqual([25, false, 3]);
    // The default is five pages.
    const l5 = ledgerThat({ accounts: await withNumber(), history: history(60) });
    expect([(await paid(wallet, l5.ledger, config, MINT)).transactions, l5.pages.length]).toEqual([50, 5]);
  });

  it('reads back to a slot and no further: nothing paid an order before the order landed', async () => {
    const wallet = await walletOf(21);
    const l = ledgerThat({ accounts: await withNumber(), history: history(25) });
    // The transactions of slots 1023, 1024 and 1025: the three newest.
    const got = await paid(wallet, l.ledger, config, MINT, { sinceSlot: 1_023n });
    expect(l.fetched).toEqual(['sig023', 'sig024', 'sig025']);
    expect([got.transactions, got.more, l.pages.length]).toEqual([3, false, 1]);
    // A slot that a page ends with exactly: the next page is asked for, and holds nothing newer.
    const edge = ledgerThat({ accounts: await withNumber(), history: history(25) });
    const all = await paid(wallet, edge.ledger, config, MINT, { sinceSlot: 1_016n });
    expect([all.transactions, edge.pages.length, edge.fetched[0]]).toEqual([10, 2, 'sig016']);
  });

  it('does not ask for a transaction that failed: it changed nothing', async () => {
    const wallet = await walletOf(21);
    const l = ledgerThat({ accounts: await withNumber(), history: history(6, [2, 5]) });
    const got = await paid(wallet, l.ledger, config, MINT);
    expect(l.fetched).toEqual(['sig001', 'sig003', 'sig004', 'sig006']);
    expect(got.transactions).toBe(4);
  });

  it('says why it read nothing: a wallet that holds no keys, a token the pool has not taken in, a transaction the ledger lists and does not hand out, a number of pages that is none', async () => {
    const wallet = await walletOf(21);
    const l = ledgerThat({ accounts: await withNumber(), history: history(3) });
    await expect(paid({}, l.ledger, config, MINT)).rejects.toMatchObject({ code: 'NO_KEYS', step: 'notes' });
    await expect(paid(wallet, ledgerThat({ history: history(3) }).ledger, config, MINT)).rejects.toMatchObject({ code: 'NO_POOL' });
    const other = new Map([[await poolNumberAddress(MINT), record(PROGRAM, 5n)]]);
    await expect(paid(wallet, ledgerThat({ accounts: other, history: history(3) }).ledger, config, MINT)).rejects.toMatchObject({ code: 'NO_POOL' });
    await expect(paid(wallet, ledgerThat({ accounts: await withNumber(), history: history(3), lost: ['sig002'] }).ledger, config, MINT)).rejects.toMatchObject({ code: 'NOT_READ', said: 'sig002' });
    for (const pages of [0, -1, 1.5, 101]) await expect(paid(wallet, l.ledger, config, MINT, { pages })).rejects.toMatchObject({ code: 'BAD_FORM' });
    // Nothing was asked of the ledger for a wallet without keys or a number of pages that is none.
    expect(l.pages).toEqual([]);
  });

  it('reads the wallet\'s own transactions too where it says which they were: each once, and none that failed or is older than was asked', async () => {
    const wallet = await walletOf(21);
    const others = { ownNew: { slot: 1_009n, failed: false }, ownMid: { slot: 1_002n, failed: false }, ownOld: { slot: 990n, failed: false }, ownFailed: { slot: 1_002n, failed: true } };
    const l = ledgerThat({ accounts: await withNumber(), history: history(3), others });
    const got = await paid(wallet, l.ledger, config, MINT, { own: ['ownNew', 'sig002', 'ownMid', 'ownFailed', 'ownOld', 'ownNew'] });
    // The market's three are asked for first, the oldest first; then the wallet's own, once each; one the market's history holds is not asked for again.
    expect(l.fetched).toEqual(['sig001', 'sig002', 'sig003', 'ownNew', 'ownMid', 'ownFailed', 'ownOld']);
    // What failed changed nothing and is not counted. With nothing said of a slot, an old one is read too.
    expect([got.transactions, got.more, l.pages.length]).toEqual([6, false, 1]);
    // Read back to a slot: the wallet's own older than that are left out, as the market's are.
    const since = ledgerThat({ accounts: await withNumber(), history: history(3), others });
    expect((await paid(wallet, since.ledger, config, MINT, { sinceSlot: 1_002n, own: ['ownNew', 'ownMid', 'ownOld'] })).transactions).toBe(4);
    // One the ledger does not have is said, by its signature.
    await expect(paid(wallet, ledgerThat({ accounts: await withNumber(), history: history(3) }).ledger, config, MINT, { own: ['ownLost'] })).rejects.toMatchObject({ code: 'NOT_READ', said: 'ownLost' });
    // With none named, nothing changes: the market's three.
    expect((await paid(wallet, ledgerThat({ accounts: await withNumber(), history: history(3), others }).ledger, config, MINT, { own: [] })).transactions).toBe(3);
  });

  it('reads a market nobody has traded at: nothing, and no page after the first', async () => {
    const wallet = await walletOf(21);
    const l = ledgerThat({ accounts: await withNumber(6n), history: [] });
    const got = await paid(wallet, l.ledger, config, MINT);
    expect([got.transactions, got.notes.length, got.number, got.more, l.pages.length]).toEqual([0, 0, 6n, false, 1]);
  });
});
V62B_FILE_28
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-launch.test.ts" <<'V62B_FILE_29'
/**
 * A launch from nothing, a purchase and a creator's fees, on a ledger: the
 * flows a page of this site runs (`shared/src/ghost-engine/flows.ts`), run
 * here with the engine's service beside a local validator.
 *
 * The ledger is the one a run of the engine starts with, but for one switch:
 * its shielded pool lets anybody add a token, as the pool's own tooling sets
 * a pool up (`tests/ghost-engine-pool.ts`). On it:
 *
 *   - a wallet that the run gave no part in any market launches a token from
 *     nothing: three transactions, and the market is open at 30 SOL;
 *   - a wallet of this site's own kind, and a wallet that holds only what a
 *     wallet extension gives a page (keys derived from one signature), each
 *     buy, with a limit taken from this site's estimate; the service fills
 *     both;
 *   - an order whose limit the market's true price is above is left alone;
 *   - the creator asks for her fees, and the service pays them;
 *   - the last slot of the order that was left alone passes, and the service
 *     pays it back by itself: all the order held, to the address it names;
 *   - a buyer sells half of what she bought: an order made of her note, which she states and signs here and has
 *     proved by the pool's prover; the service fills it, and she finds the SOL and the rest of her note;
 *   - a second sale, of the rest, is handed on with one bit turned in what it carries for a proof: the pool's
 *     program fails it when the node tries it, nothing is sent, and the rest is still hers;
 *   - she takes half of what her sale brought out of the pool, to her own address, and then the rest whole, to an
 *     address that held nothing; the maker of the order that was paid back takes it out, after two transactions
 *     that were changed once they were proved, one to take a lamport more and one to pay another address, were
 *     failed by the pool's program; the creator takes her fees out;
 *   - the second buyer, whose wallet holds only what a wallet extension gives a page, sells her whole note, and
 *     takes out all that the sale brought;
 *   - the first buyer sells half of what she has left and buys again with half of what that brings, from inside
 *     the pool: an order to buy, made of the note of SOL the sale brought. No lamport of it stands on the ledger;
 *   - every order that was made is told what became of it, by the tags the service publishes what it pays under
 *     and by nothing else: filled, or paid back, in the transaction in which its maker found what it was paid;
 *   - the first buyer tries to take her tokens out of the engine's ring, in the two ways the pool would let her
 *     (`tests/ghost-engine-exits.ts`): in the open, to her own token account, and without anything in the open,
 *     as a note of the pool's default ring for another wallet. The engine's program fails both when the node
 *     tries them, nothing is sent, and nothing left: the tokens of a launch stay in the pool;
 *   - a second launch is taken up again from its token;
 *   - and each of them reads what the market paid it, from the ledger, with
 *     the pool's SDK and its own viewing key: the buyers what they bought,
 *     the creator her fees, whoever was paid nothing, nothing, and the maker
 *     of the order that was paid back, a note that says so.
 *
 * What the service shows after each fill, and what each wallet finds, is held
 * against this repository's own arithmetic. The pool numbers a launched token
 * when it takes it in, the service reads that number from the pool's own
 * account, and a wallet resolves it through the same account: a note that
 * named any other number would not be found. The service makes the proofs
 * of everything but the sales and the takings out: those are the wallets'
 * own, made where `GHOST_ENGINE_PROVER` says the pool's prover is. It runs
 * only where `GHOST_ENGINE_RUN` names the run, `GHOST_ENGINE_OPEN_LEDGER` a
 * validator started anew from it with that one switch on,
 * `GHOST_ENGINE_SERVICE` the service's program, `GHOST_ENGINE_RELATION` a
 * copy of the run's market relation, `GHOST_ENGINE_REFUND` one of its refund
 * relation, and `GHOST_ENGINE_LAUNCH_HOME` a folder this test may fill. Where `GHOST_ENGINE_LEDGER_RECORD` names a file, every
 * transaction the flows sent is written to it, and where
 * `GHOST_ENGINE_NOTES_RECORD` names one, every note a wallet found: whose it
 * is, of what, how much, where in the pool's tree, its commitment, the
 * transaction that made it, and whether it is an order paid back. Where
 * `GHOST_ENGINE_FATES_RECORD` names one, every order with what became of it:
 * the transaction that paid it and where its notes are, and what its maker
 * kept of it, from which anybody makes its tags again. Where
 * `GHOST_ENGINE_REFUSED_RECORD` names one, the two ways out that were
 * refused: the error the node named, whether the pool's prover had made a
 * proof for it, and the instruction as it was handed to the node.
 */
import { appendFileSync } from 'node:fs';
import { decodeSplAssetCounter, decodeSplAssetRegistry } from '@heliuslabs/spr/interface';
import { getSplAssetCounterAddress, getSplAssetRegistryAddress } from '@heliuslabs/spr/addresses';
import { AssetRegistry, type IndexedShieldedTransaction, SOL_MINT, Wallet, decryptTransactions } from '@heliuslabs/spr/transaction';
import { type Address, getAddressDecoder, getAddressEncoder } from '@solana/kit';
import { afterAll, describe, expect, it } from 'vitest';
import { type Bought, type BoughtWithNote, type EngineWallet, type KeptTerms, type Launched, type MarketNote, type Sold, type TakenOut, FlowError, HISTORY_PAGE, askForFees, buy, buyWithNote, land, launch, launchCost, limitWithTolerance, openMarket, paid, sell, takeOut, whatBecame } from '../shared/src/ghost-engine/flows.js';
import { COMPUTE_UNITS } from '../shared/src/ghost-engine/instructions.js';
import { MINT_BYTES, POOL, anybodyMayAddATokenToThePool, launchMintInstructions, poolAccountAddress, poolAccountInstruction, poolConfigAddress, readLaunchMint } from '../shared/src/ghost-engine/mint.js';
import { shieldedTransactions } from '../shared/src/ghost-engine/notes.js';
import { marketAddress, termsBytes } from '../shared/src/ghost-engine/order.js';
import { type Fill, type MarketState, type Phase, START_VALUATION, SUPPLY, fill, openingState, quoteOfView, roundedDown, valuationOf } from '../shared/src/ghost-engine/profile.js';
import { drawMintSeed } from '../shared/src/ghost-engine/draw.js';
import { NOTE_OF_THE_DEFAULT_RING, TOKEN_IN_THE_OPEN, type WayOut, asTheNodeWritesIt, noteOfTheDefaultRing, ownTokenAccount, poolTokenAccount, tokenInTheOpen } from './ghost-engine-exits.js';
import { RUN } from './ghost-engine-run.js';
import { LEAST_FEE, STAND_IN_PROVER, type Stand, standUp } from './ghost-engine-stand.js';

const LEDGER: string | undefined = process.env['GHOST_ENGINE_OPEN_LEDGER'] || undefined;
const SERVICE: string | undefined = process.env['GHOST_ENGINE_SERVICE'] || undefined;
const RELATION: string | undefined = process.env['GHOST_ENGINE_RELATION'] || undefined;
const REFUND: string | undefined = process.env['GHOST_ENGINE_REFUND'] || undefined;
const HOME: string | undefined = process.env['GHOST_ENGINE_LAUNCH_HOME'] || undefined;
const PROVER: string | undefined = process.env['GHOST_ENGINE_PROVER'] || undefined;
const ALL = Boolean(RUN && LEDGER && SERVICE && RELATION && REFUND && HOME && PROVER);
const NOT_ALL = 'the run, a validator started from it whose pool lets anybody add a token, the service built from it, a copy of each of its two relations, a folder for the service and the pool\'s prover are not all named';

const NOTES: string | undefined = process.env['GHOST_ENGINE_NOTES_RECORD'] || undefined;
const FATES: string | undefined = process.env['GHOST_ENGINE_FATES_RECORD'] || undefined;
const REFUSED: string | undefined = process.env['GHOST_ENGINE_REFUSED_RECORD'] || undefined;
/** Writes down the notes a wallet found, for whoever looks at the ledger afterwards. */
const found = (who: string, notes: readonly MarketNote[]): void => {
  if (NOTES) for (const note of notes) appendFileSync(NOTES, `${who}\t${note.asset}\t${note.amount}\t${note.leaf}\t${note.hash}\t${note.slot}\t${note.signature}\t${note.paidBack ? 'back' : 'paid'}\n`);
};

const SOL = 1_000_000_000n;
/** For how many slots the order that is left alone is good: long enough for the service to look at it while it is, short enough to wait for. */
const SHORT_LIFE = 60n;
/** How the service of this file shows a market: in steps of so many slots, rounded down to so many digits. */
const STEP_SLOTS = 8;
const DIGITS = 3;
const BPS = 400n;
const amountOf = (tokenAccount: Uint8Array | undefined): bigint => (tokenAccount && tokenAccount.length === 165 ? new DataView(tokenAccount.buffer, tokenAccount.byteOffset).getBigUint64(64, true) : -1n);

describe.skipIf(!ALL)('a launch from nothing, a purchase and a creator\'s fees, on a ledger', () => {
  let stand: Stand | undefined;
  let launched: Launched | undefined;
  /** Where the launch profile says the market of the first launch stands. */
  let state: MarketState = openingState();
  const count = { launches: 0, orders: 0, fills: 0, left: 0, claims: 0, paidBack: 0, sales: 0, sold: 0, refused: 0, exits: 0, changed: 0, found: 0, foundNothing: 0, tried: 0, inside: 0, insideFilled: 0, fates: 0, keptIn: 0 };
  /** The order the service leaves alone, and later pays back. */
  let leftAlone: Bought | undefined;
  /** The sale that got through. */
  let sale: Sold | undefined;
  /** Every order that was made, as its maker keeps it: its terms, and the commitment of its note. */
  const kept: { readonly name: string; readonly who: string; readonly slot: bigint; readonly order: KeptTerms }[] = [];
  const keep = (name: string, who: string, made: Pick<Bought | Sold | BoughtWithNote, 'terms' | 'orderNote' | 'slot'>): KeptTerms => {
    const order = { terms: made.terms, note: made.orderNote };
    kept.push({ name, who, slot: made.slot, order });
    return order;
  };
  /** The transactions of her own the first buyer has to name to read her notes: her orders made of notes, and what she took out. */
  const ownOfBob: string[] = [];
  /** The lamports that left the pool: first half of what the sale brought, then the rest. */
  const exits: TakenOut[] = [];
  /** Addresses nobody holds a key for and that hold nothing: 32 bytes of one value each. */
  const encode = getAddressEncoder();
  const [EMPTY, OTHER, THIEF] = [0x60, 0x61, 0x62].map((value) => getAddressDecoder().decode(new Uint8Array(32).fill(value))) as [Address, Address, Address];
  /** A number as the ledger writes one: eight bytes, the lowest first. */
  const u64 = (value: bigint): Uint8Array => {
    const out = new Uint8Array(8);
    new DataView(out.buffer).setBigUint64(0, value, true);
    return out;
  };
  /** Other bytes in the one place that holds these. Where there is no such place, or more than one, it is said. */
  const replaced = (bytes: Uint8Array, was: ArrayLike<number>, now: ArrayLike<number>): Uint8Array => {
    const at: number[] = [];
    for (let i = 0; i + was.length <= bytes.length; i += 1) if (Array.prototype.every.call(was, (byte: number, j: number) => bytes[i + j] === byte)) at.push(i);
    if (at.length !== 1 || was.length !== now.length) throw new Error(`the bytes that were to be changed stand in ${at.length} places of the transaction, not in one`);
    const out = Uint8Array.from(bytes);
    out.set(Array.from(now), at[0]);
    return out;
  };
  /**
   * Takes lamports out for a wallet, writes the transaction down, and holds what the ledger says against it: one
   * instruction, within the units it asked for; the address got what left the pool, to the lamport; and the wallet
   * paid the fee of the transaction and what the pool takes for a transaction of a ring.
   */
  const takenOut = async (s: Stand, name: string, wallet: EngineWallet, note: MarketNote, lamports: bigint, to: Address): Promise<TakenOut> => {
    const before = await s.ledger.balance(wallet.address);
    const held = await s.ledger.balance(to);
    const sentBefore = s.sent();
    const done = await takeOut(wallet, s.ledger, s.config, note, lamports, to, {}, s.spend()).catch((error: unknown) => {
      throw new Error(`the lamports did not get out: ${error instanceof FlowError ? `${error.code} at ${error.step}: ${error.message} What was said: ${error.said || 'nothing more'}` : String(error)}`);
    });
    await s.seen(name, done.signature);
    exits.push(done);
    count.exits += 1;
    const sent = await s.transaction(done.signature);
    expect([sent.instructions, s.sent()], name).toEqual([1, sentBefore + 1]);
    expect(sent.unitsConsumed, name).toBeLessThan(BigInt(COMPUTE_UNITS.exit));
    const cost = sent.fee + 5_000n;
    const after = await s.ledger.balance(wallet.address);
    if (to === wallet.address) expect(after, name).toBe(before + lamports - cost);
    else expect([after, await s.ledger.balance(to)], name).toEqual([before - cost, held + lamports]);
    facts.exitUnits.push(sent.unitsConsumed);
    facts.exitCost.push(cost);
    facts.out.push(lamports);
    return done;
  };
  const facts = { cost: 0n, tokenUnits: 0n, marketUnits: 0n, openingUnits: 0n, saleUnits: 0n, saleBytes: 0, saleCost: 0n, sold: 0n, got: 0n, failedWith: '', exitUnits: [] as bigint[], exitCost: [] as bigint[], out: [] as bigint[], changedSaid: [] as string[], soldWhole: 0n, gotWhole: 0n, fees: 0n, soldAgain: 0n, gotAgain: 0n, spentInside: 0n, restInside: 0n, boughtInside: 0n, insideUnits: 0n, insideCost: 0n, filledOrders: 0, paidBackOrders: 0, triedOut: 0n, triedAway: 0n, keptInSaid: [] as string[], keptInProved: 0 };
  /**
   * Hands a way out of the engine's ring to the node as a wallet would, and holds the answer: the node tried the
   * transaction, the engine's program failed it with the error that is expected, and the pool's program failed
   * nothing: it was not asked. Nothing was sent, and it cost nothing.
   */
  const refusedByTheEngine = async (s: Stand, name: string, wallet: EngineWallet, way: WayOut, code: number): Promise<void> => {
    const lamports = await s.ledger.balance(wallet.address);
    const sentBefore = s.sent();
    const answer = await land(wallet, s.ledger, 'exit', way.instructions, 400_000, {}).then(() => null, (error: unknown) => error);
    expect(answer, `${name}: a transaction that would take a token out of the engine's ring must not get through`).toBeInstanceOf(FlowError);
    const why = answer as FlowError;
    expect([why.code, why.step], why.said).toEqual(['NOT_SENT', 'exit']);
    expect(why.said, name).toContain(`Program ${s.program} failed: ${asTheNodeWritesIt(code)}`);
    expect(why.said, name).not.toContain(`Program ${POOL} failed`);
    expect([await s.ledger.balance(wallet.address), s.sent()], name).toEqual([lamports, sentBefore]);
    facts.keptInSaid.push(asTheNodeWritesIt(code));
    if (way.proved) facts.keptInProved += 1;
    if (REFUSED) appendFileSync(REFUSED, `${name}\t${code}\t${way.proved ? 'proved' : 'not proved'}\t${Buffer.from(way.door.data ?? new Uint8Array()).toString('hex')}\t${way.said.replace(/\s+/g, ' ').slice(0, 600)}\n`);
    count.keptIn += 1;
  };
  /** How far this file has come. Each step needs the one before it: one that did not get through fails the rest at once. */
  let reached = 0;
  const cameAfter = (step: number): Stand => {
    expect(reached, 'an earlier step of this file did not get through').toBe(step);
    if (!stand) throw new Error('the stand is not up');
    return stand;
  };
  const viewOf = (of: MarketState): { phase: Phase; valuation: bigint } => ({ phase: of.phase, valuation: roundedDown(valuationOf(of), DIGITS) });
  /** Asks this site for a market until it shows what is waited for, or a minute has passed: the site keeps an answer for a moment. */
  const shown = async (s: Stand, mint: Address, until: (valuation: bigint | null) => boolean): Promise<bigint | null> => {
    let last: bigint | null = null;
    for (let i = 0; i < 120; i++) {
      const market = await s.site.market(mint);
      last = market.shown ? market.valuation : null;
      if (until(last)) return last;
      await new Promise((resolve) => setTimeout(resolve, 500));
    }
    return last;
  };

  afterAll(async () => {
    await stand?.stop();
  });

  it('stands on a ledger whose pool lets anybody add a token, with the service beside it and this site in front', async () => {
    expect(reached).toBe(0);
    stand = await standUp({ run: RUN ?? '', ledger: LEDGER ?? '', service: SERVICE ?? '', relation: RELATION ?? '', refund: REFUND ?? '', home: HOME ?? '', stepSlots: STEP_SLOTS, digits: DIGITS, record: process.env['GHOST_ENGINE_LEDGER_RECORD'] || undefined, prover: PROVER });
    const config = await stand.data(await poolConfigAddress());
    expect(config && anybodyMayAddATokenToThePool(config)).toBe(true);
    // The pool of the run has numbered three tokens: the next one it takes in gets the number 5.
    expect(decodeSplAssetCounter((await stand.data(await getSplAssetCounterAddress())) ?? new Uint8Array()).nextId).toBe(5n);
    const status = await stand.operator.status();
    expect([status.markets, status.open, status.orders]).toEqual([0n, 0n, 0n]);
    reached = 1;
  }, 300_000);

  it('launches a token from nothing: three transactions of a wallet the run gave no market, and the market is open at 30 SOL', async () => {
    const s = cameAfter(1);
    const creator = s.wallet('alice', 'own');
    const before = await s.ledger.balance(creator.address);
    const steps: string[] = [];
    launched = await launch(creator, s.ledger, s.site, s.config, { name: 'Launchpad Flow', symbol: 'LFLOW', link: 'https://example.org/lflow', bps: Number(BPS) as 400 }, { progress: (step, at) => steps.push(`${step} ${at}`) });
    expect(steps).toEqual(['token begun', 'token done', 'market begun', 'market done', 'address begun', 'address done', 'opening begun', 'opening done']);
    expect(launched.registered).toBe(true);
    for (const name of ['token', 'market', 'opening'] as const) await s.seen(name, launched.signatures[name]);
    // The mint: the whole supply, six decimals, nobody able to freeze, and nobody able to mint any more.
    expect(readLaunchMint((await s.data(launched.mint)) ?? new Uint8Array())).toEqual({ ready: true, authority: null });
    // The whole supply is in the pool's own account for the token, which this launch created; the creator kept none.
    const vault = await s.data(await poolAccountAddress(launched.mint));
    expect(amountOf(vault)).toBe(SUPPLY);
    const creatorsOwn = (await s.transaction(launched.signatures.token)).instructions;
    expect(creatorsOwn).toBe(5);
    // The pool numbered the token: the first it was asked to take in after the three the ledger starts with.
    const entry = decodeSplAssetRegistry((await s.data(await getSplAssetRegistryAddress(launched.mint))) ?? new Uint8Array());
    expect([entry.mint, entry.assetId]).toEqual([launched.mint, 5n]);
    expect(decodeSplAssetCounter((await s.data(await getSplAssetCounterAddress())) ?? new Uint8Array()).nextId).toBe(6n);
    // The market: its account, and what the public is shown of it.
    expect((await s.data(launched.market))?.length).toBe(1008);
    expect(await shown(s, launched.mint, (v) => v !== null)).toBe(START_VALUATION);
    const status = await s.operator.status();
    expect([status.markets, status.open]).toEqual([1n, 1n]);
    // What it took: the units of each transaction, of those it asked for, and what it cost its creator.
    const [token, market, opening] = [await s.transaction(launched.signatures.token), await s.transaction(launched.signatures.market), await s.transaction(launched.signatures.opening)];
    expect([token.instructions, market.instructions, opening.instructions]).toEqual([5, 2, 1]);
    // Each got through on what it asked for. How much room it had is said at the end, not required here: what an
    // instruction takes varies with the addresses it derives.
    expect(token.unitsConsumed).toBeLessThan(BigInt(COMPUTE_UNITS.mint + COMPUTE_UNITS.poolAccount));
    expect(market.unitsConsumed).toBeLessThan(BigInt(COMPUTE_UNITS.createMarket + COMPUTE_UNITS.deposit));
    expect(opening.unitsConsumed).toBeLessThan(BigInt(COMPUTE_UNITS.opening));
    const cost = before - (await s.ledger.balance(creator.address));
    expect(cost).toBeLessThanOrEqual(await launchCost(s.ledger));
    expect(cost).toBeGreaterThan((await launchCost(s.ledger)) - 100_000n);
    Object.assign(facts, { cost, tokenUnits: token.unitsConsumed, marketUnits: market.unitsConsumed, openingUnits: opening.unitsConsumed });
    count.launches += 1;
    state = openingState();
    reached = 2;
  }, 600_000);

  /** A purchase through the flow, then a turn of the service, which fills it; then the buyer reads what she was paid. */
  const purchase = async (s: Stand, wallet: EngineWallet, who: string, name: string, lamports: bigint): Promise<Bought> => {
    const done = await order(s, wallet, name, lamports);
    if (!launched || !done.filled) return done.bought;
    // What the market paid her since her order landed: one transaction of the market, and in it one note of hers,
    // of the launched token, for what this repository computes the fill to give. She gets no lamports back.
    const got = await paid(wallet, s.ledger, s.config, launched.mint, { sinceSlot: done.bought.slot });
    expect(got.notes.map((note) => [note.asset, note.amount, note.ring, note.spent])).toEqual([[launched.mint, done.filled.out, s.program, false]]);
    expect([got.tokens, got.lamports, got.number, got.transactions, got.more]).toEqual([done.filled.out, done.filled.change, 5n, 1, false]);
    expect(done.filled.change).toBe(0n);
    // The note is of the transaction that filled the order, and it came after the order.
    expect(got.notes[0]?.slot).toBeGreaterThan(done.bought.slot);
    found(who, got.notes);
    count.found += got.notes.length;
    count.tried += got.tried;
    return done.bought;
  };
  const order = async (s: Stand, wallet: EngineWallet, name: string, lamports: bigint): Promise<{ readonly bought: Bought; readonly filled: Fill | null }> => {
    if (!launched) throw new Error('nothing was launched');
    // What this site says the purchase would get is what this repository computes from what is shown.
    const view = viewOf(state);
    expect(await shown(s, launched.mint, (v) => v === view.valuation)).toBe(view.valuation);
    const own = quoteOfView(view, BPS, 'buy', lamports, LEAST_FEE);
    expect(own.quoted).toBe(true);
    const done = await buy(wallet, s.ledger, s.site, s.config, launched.mint, lamports, { toleranceBps: 300, goodForSlots: 750n });
    await s.seen(name, done.signature);
    keep(name, name.slice('order_of_'.length), done);
    count.orders += 1;
    if (!own.quoted) return { bought: done, filled: null };
    expect(done.estimate).toEqual(own);
    expect(done.terms.limit).toBe(limitWithTolerance('buy', own.price, 300));
    expect(done.terms.pay).toBe(wallet.shielded);
    // The fill is made from the market as it is, and the limit is far enough from the estimate for it.
    const filled = fill(state, BPS, 'buy', lamports, done.terms.limit);
    expect(filled, 'the true price is within the limit').not.toBeNull();
    if (!filled) return { bought: done, filled: null };
    const turn = await s.operator.work();
    expect(turn, 'what the service said of its turn').toMatch(/(^| )delivered=fill-/);
    count.fills += 1;
    state = filled.next;
    expect(await shown(s, launched.mint, (v) => v !== view.valuation)).toBe(viewOf(state).valuation);
    return { bought: done, filled };
  };

  it('fills the purchase of a wallet of this site\'s own kind: the limit is the estimate and a tolerance', async () => {
    const s = cameAfter(2);
    await purchase(s, s.wallet('bob', 'own'), 'bob', 'order_of_bob', 2n * SOL);
    if (!launched) return;
    // Nobody else finds anything in the same transactions: not a wallet that will buy next, not the market's
    // creator, whose fees are owed and not paid yet. They read the market's whole history: its creation, its
    // opening and the fill.
    for (const who of ['carol', 'alice', 'stranger']) {
      const other = await paid(s.wallet(who, 'own'), s.ledger, s.config, launched.mint);
      expect([other.notes.length, other.tokens, other.lamports, other.number, other.transactions, other.more], who).toEqual([0, 0n, 0n, 5n, 3, false]);
      expect(other.tried, who).toBeGreaterThan(0);
      count.foundNothing += 1;
    }
    reached = 3;
  }, 600_000);

  it('fills the purchase of a wallet that holds only what a wallet extension gives a page: keys derived from one signature', async () => {
    const s = cameAfter(3);
    const carol = s.wallet('carol', 'extension');
    // The same person either way: the keys derived from her wallet's signature are the keys of her shielded keypair.
    expect(carol.shielded.toBytes()).toEqual(s.wallet('carol', 'own').shielded.toBytes());
    await purchase(s, carol, 'carol', 'order_of_carol', SOL / 2n);
    expect(valuationOf(state)).toBeGreaterThan(START_VALUATION);
    if (!launched) return;
    // Her keys read the same, whichever way they were made: what her wallet of this site's own kind finds is the note
    // her extension's keys found.
    const same = await paid(s.wallet('carol', 'own'), s.ledger, s.config, launched.mint);
    const hers = await paid(carol, s.ledger, s.config, launched.mint);
    expect(same.notes).toEqual(hers.notes);
    expect(hers.notes.length).toBe(1);
    reached = 4;
  }, 600_000);

  it('leaves an order alone whose limit the market\'s true price is above: filled at the true price, or not at all', async () => {
    const s = cameAfter(4);
    if (!launched) return;
    const view = viewOf(state);
    const lamports = SOL;
    const own = quoteOfView(view, BPS, 'buy', lamports, LEAST_FEE);
    expect(own.quoted).toBe(true);
    if (!own.quoted) return;
    // What is shown is rounded down, so the estimate is below the market's true price: an order with no tolerance names a limit the fill is above.
    expect(valuationOf(state)).toBeGreaterThan(view.valuation);
    expect(fill(state, BPS, 'buy', lamports, own.price)).toBeNull();
    const done = await buy(s.wallet('stranger', 'own'), s.ledger, s.site, s.config, launched.mint, lamports, { toleranceBps: 0, goodForSlots: SHORT_LIFE });
    leftAlone = done;
    await s.seen('order_left_alone', done.signature);
    const waits = keep('order_left_alone', 'stranger', done);
    count.orders += 1;
    expect(done.terms.limit).toBe(own.price);
    const turn = await s.operator.work();
    expect(turn, 'what the service said of its turn').not.toMatch(/delivered=/);
    // (The service looked at it while it was good: an order whose last slot has passed is not left alone.)
    expect(await s.ledger.slot()).toBeLessThanOrEqual(done.terms.lastSlot);
    // Nothing paid it, and it can still be filled: it is waiting.
    expect((await whatBecame(s.ledger, s.config, launched.mint, [waits])).fates).toEqual([{ state: 'waiting' }]);
    count.left += 1;
    const status = await s.operator.status();
    expect([status.markets, status.open, status.orders]).toEqual([1n, 1n, 1n]);
    // An order that was left alone was paid nothing: its maker finds nothing, in all of the market's history.
    const nothing = await paid(s.wallet('stranger', 'own'), s.ledger, s.config, launched.mint);
    expect([nothing.notes.length, nothing.tokens, nothing.lamports, nothing.transactions]).toEqual([0, 0n, 0n, 4]);
    count.foundNothing += 1;
    // The price does not move: nothing was filled.
    await new Promise((resolve) => setTimeout(resolve, 400 * (STEP_SLOTS + 2) + 2_500));
    expect(await shown(s, launched.mint, () => true)).toBe(view.valuation);
    reached = 5;
  }, 600_000);

  it('pays the creator her share of the fees when she asks for it through this site', async () => {
    const s = cameAfter(5);
    if (!launched) return;
    // The launch gave the service her address; asking gives it again, which changes nothing.
    expect(await askForFees(s.wallet('alice', 'own'), s.site, launched.mint)).toEqual({ registered: true, asked: 'queued' });
    const turn = await s.operator.work();
    expect(turn, 'what the service said of its turn').toMatch(/(^| )delivered=claim-[0-9a-f]+-creator-/);
    count.claims += 1;
    expect(state.creator).toBeGreaterThan(0n);
    // She finds her fees: one note of lamports, for what this repository computes the two fills to owe her, in the
    // newest transaction of the market. She holds none of her own token.
    const alice = s.wallet('alice', 'own');
    const fees = await paid(alice, s.ledger, s.config, launched.mint);
    expect(fees.notes.map((note) => [note.asset, note.amount, note.ring, note.spent])).toEqual([[SOL_MINT, state.creator, s.program, false]]);
    expect([fees.tokens, fees.lamports, fees.transactions, fees.more]).toEqual([0n, state.creator, 5, false]);
    found('alice', fees.notes);
    count.found += fees.notes.length;
    // The buyers still hold what they bought: nothing the market did since spent it.
    for (const who of ['bob', 'carol']) {
      const held = await paid(s.wallet(who, 'own'), s.ledger, s.config, launched.mint);
      expect([held.notes.length, held.notes.every((note) => !note.spent && note.asset === launched?.mint), held.lamports], who).toEqual([1, true, 0n]);
    }
    // Left as the ring made them, the same transactions hold nothing for anybody: an output of this ring names its
    // recipient neither by its tag nor by a key. The pool's SDK is handed them as they are.
    const market = await marketAddress(s.config.program, launched.mint, s.config.service.viewingPublicKey.toBytes());
    const asTheyAre: IndexedShieldedTransaction[] = [];
    for (const entry of [...(await s.ledger.history(market.account, HISTORY_PAGE))].reverse()) {
      const transaction = await s.ledger.transaction(entry.signature);
      if (transaction) asTheyAre.push(...shieldedTransactions(transaction, POOL));
    }
    // An opening, two fills and a payment of fees: four transacts of the pool, each called by the engine's program.
    expect(asTheyAre.map((one) => one.ringProgramId)).toEqual([s.program, s.program, s.program, s.program]);
    for (const who of ['alice', 'bob', 'carol']) {
      const keys = s.wallet(who, 'own').keys;
      if (!keys) throw new Error('the stand\'s wallets hold their keys');
      const wallet = new Wallet({ identity: keys.address(), registry: new AssetRegistry([[5n, launched.mint]]) });
      const report = await decryptTransactions({ wallet, keys, transactions: asTheyAre });
      expect([wallet.utxos().length, report.storedUtxos], who).toEqual([0, 0]);
    }
    reached = 6;
  }, 600_000);

  it('pays back the order nobody filled when its last slot has passed: the service does, by itself, and its maker finds the note', async () => {
    const s = cameAfter(6);
    if (!launched || !leftAlone) return;
    // The last slot of the order passes. Nobody can fill it any more.
    for (let waited = 0; (await s.ledger.slot()) <= leftAlone.terms.lastSlot; waited++) {
      if (waited > 600) throw new Error('the last slot of the order did not pass');
      await new Promise((resolve) => setTimeout(resolve, 400));
    }
    // It has lapsed: nothing paid it, and nothing can fill it now.
    const lapsed = kept.find((one) => one.name === 'order_left_alone');
    if (!lapsed) throw new Error('the order that was left alone was not kept');
    expect((await whatBecame(s.ledger, s.config, launched.mint, [lapsed.order])).fates).toEqual([{ state: 'lapsed' }]);
    // The service has nothing to pay and nothing to fill: its turn pays the order back, through the refund door.
    const turn = await s.operator.work();
    expect(turn, 'what the service said of its turn').toMatch(/(^| )delivered=refund-\d+-s\d+$/);
    count.paidBack += 1;
    const status = await s.operator.status();
    expect([status.markets, status.open, status.orders]).toEqual([1n, 1n, 0n]);
    // Its maker finds it: one note of lamports, all the order held, and it says that it is an order paid back.
    const back = await paid(s.wallet('stranger', 'own'), s.ledger, s.config, launched.mint);
    expect(back.notes.map((note) => [note.asset, note.amount, note.ring, note.spent, note.paidBack])).toEqual([[SOL_MINT, leftAlone.lamports, s.program, false, true]]);
    expect([back.tokens, back.lamports, back.transactions, back.more]).toEqual([0n, leftAlone.lamports, 6, false]);
    found('stranger', back.notes);
    count.found += back.notes.length;
    // Nobody else was paid by it, and what the others hold is no order paid back.
    for (const who of ['alice', 'bob', 'carol']) {
      const held = await paid(s.wallet(who, 'own'), s.ledger, s.config, launched.mint);
      expect([held.notes.length, held.notes.some((note) => note.paidBack)], who).toEqual([1, false]);
    }
    // A turn after it finds nothing to do: the order is paid back once.
    expect(await s.operator.work(), 'what the service said of its next turn').toBe('idle');
    // The price does not move: an order paid back is no trade.
    await new Promise((resolve) => setTimeout(resolve, 400 * (STEP_SLOTS + 2) + 2_500));
    expect(await shown(s, launched.mint, () => true)).toBe(viewOf(state).valuation);
    reached = 7;
  }, 600_000);

  it('sells half of what a buyer bought: an order made of her note, stated and signed here and proved by the pool\'s prover; the service fills it, and she finds the SOL', async () => {
    const s = cameAfter(7);
    if (!launched) return;
    const bob = s.wallet('bob', 'own');
    // What she holds: the one note her purchase bought.
    const before = await paid(bob, s.ledger, s.config, launched.mint);
    expect(before.notes.map((note) => [note.asset, note.spent, note.ring])).toEqual([[launched.mint, false, s.program]]);
    const note = before.notes[0];
    if (!note) return;
    const amount = note.amount / 2n;
    // What this site says the sale would get is what this repository computes from what is shown.
    const view = viewOf(state);
    expect(await shown(s, launched.mint, (v) => v === view.valuation)).toBe(view.valuation);
    const own = quoteOfView(view, BPS, 'sell', amount, LEAST_FEE);
    expect(own.quoted).toBe(true);
    if (!own.quoted) return;
    const lamports = await s.ledger.balance(bob.address);
    // Where it does not get through, what was said is said here: the words of the pool's SDK, or of the prover.
    const done = await sell(bob, s.ledger, s.site, s.config, launched.mint, note, amount, { toleranceBps: 300, goodForSlots: 750n }, s.spend()).catch((error: unknown) => {
      throw new Error(`the sale did not get through: ${error instanceof FlowError ? `${error.code} at ${error.step}: ${error.message} What was said: ${error.said || 'nothing more'}` : String(error)}`);
    });
    await s.seen('sale_of_bob', done.signature);
    keep('sale_of_bob', 'bob', done);
    ownOfBob.push(done.signature);
    sale = done;
    count.sales += 1;
    expect(done.estimate).toEqual(own);
    expect([done.terms.side, done.terms.limit, Buffer.from(done.terms.pay.toBytes()).toString('hex'), done.amount, done.rest]).toEqual(['sell', limitWithTolerance('sell', own.price, 300), Buffer.from(bob.shielded.toBytes()).toString('hex'), amount, note.amount - amount]);
    // One instruction, and it got through on what it asked for. It cost her wallet the fee of its transaction and
    // what the pool takes for a transaction of a ring, and no token moved on the ledger: the note never left the pool.
    const sent = await s.transaction(done.signature);
    expect(sent.instructions).toBe(1);
    expect(sent.unitsConsumed).toBeLessThan(BigInt(COMPUTE_UNITS.ownNotes));
    const cost = lamports - (await s.ledger.balance(bob.address));
    expect(cost).toBe(sent.fee + 5_000n);
    Object.assign(facts, { saleUnits: sent.unitsConsumed, saleCost: cost, sold: amount });
    // The market's history does not hold the sale: read by the market alone, her note still looks unspent.
    const untold = await paid(bob, s.ledger, s.config, launched.mint);
    expect(untold.notes.map((one) => [one.amount, one.spent])).toEqual([[note.amount, false]]);
    // Told which transaction was hers, she finds the note spent, and the rest hers again, made by that transaction.
    const told = await paid(bob, s.ledger, s.config, launched.mint, { own: [done.signature] });
    expect(told.notes.map((one) => [one.asset, one.amount, one.spent, one.signature === done.signature, one.paidBack])).toEqual([[launched.mint, note.amount, true, false, false], [launched.mint, note.amount - amount, false, true, false]]);
    expect([told.tokens, told.lamports, told.transactions]).toEqual([note.amount - amount, 0n, before.transactions + 1]);
    // Nobody else finds anything in it: not the creator, not another buyer.
    for (const who of ['alice', 'carol']) {
      const other = await paid(s.wallet(who, 'own'), s.ledger, s.config, launched.mint, { own: [done.signature] });
      expect(other.notes.some((one) => one.signature === done.signature), who).toBe(false);
    }
    // The service fills it, at the market's true price, which the limit allows; and the price moves down.
    const filled = fill(state, BPS, 'sell', amount, done.terms.limit);
    expect(filled, 'the true price is within the limit').not.toBeNull();
    if (!filled) return;
    const turn = await s.operator.work();
    expect(turn, 'what the service said of its turn').toMatch(/(^| )delivered=fill-/);
    count.sold += 1;
    state = filled.next;
    expect(await shown(s, launched.mint, (v) => v !== view.valuation)).toBe(viewOf(state).valuation);
    expect(viewOf(state).valuation).toBeLessThan(view.valuation);
    // She finds the SOL: one more note, of lamports, for what this repository computes the fill to give.
    const after = await paid(bob, s.ledger, s.config, launched.mint, { own: [done.signature] });
    expect(after.notes.map((one) => [one.asset, one.amount, one.spent, one.paidBack])).toEqual([[launched.mint, note.amount, true, false], [launched.mint, note.amount - amount, false, false], [SOL_MINT, filled.out, false, false]]);
    expect([after.tokens, after.lamports]).toEqual([note.amount - amount, filled.out]);
    expect(after.notes[2]?.slot).toBeGreaterThan(done.slot);
    Object.assign(facts, { got: filled.out });
    found('bob', after.notes.slice(1));
    count.found += 2;
    const status = await s.operator.status();
    expect([status.markets, status.open, status.orders, status.unread]).toEqual([1n, 1n, 0n, 0n]);
    reached = 8;
  }, 600_000);

  it('gets nothing through with anything else where the proof goes: the pool\'s program fails a sale that carries the proof with one bit turned, nothing is sent, and the note is still hers', async () => {
    const s = cameAfter(8);
    if (!launched || !sale) return;
    const bob = s.wallet('bob', 'own');
    const made = sale.signature;
    // What she holds now: the rest of the note she sold from.
    const held = await paid(bob, s.ledger, s.config, launched.mint, { own: [made] });
    const rest = held.notes.find((note) => note.asset === launched?.mint && !note.spent);
    expect(rest?.amount).toBe(sale.rest);
    const asSheDoes = bob.prove;
    if (!rest || !asSheDoes) throw new Error('the rest of the note, or what her wallet has a proof made with, is not there');
    // Her wallet has the proof made as it should, and hands on another: the last bit of its first part is turned.
    let asked = 0;
    const other: EngineWallet = {
      ...bob,
      prove: async (assembled) => {
        const proof = await asSheDoes(assembled);
        asked += 1;
        const a = Uint8Array.from(proof.a);
        a[31] = (a[31] ?? 0) ^ 1;
        return { ...proof, a } as never;
      },
    };
    const lamports = await s.ledger.balance(bob.address);
    const sentBefore = s.sent();
    const answer = await sell(other, s.ledger, s.site, s.config, launched.mint, rest, rest.amount, { toleranceBps: 300, goodForSlots: 750n }, s.spend()).then(() => null, (error: unknown) => error);
    expect(answer, 'a sale that carries something else than its proof must not get through').toBeInstanceOf(FlowError);
    const why = answer as FlowError;
    // The node runs a transaction before it sends it on. The pool's program failed this one there: it was not sent.
    expect([why.code, why.step, asked], why.said).toEqual(['NOT_SENT', 'order', 1]);
    const failed = `Program ${POOL} failed: `;
    expect(why.said).toContain(failed);
    Object.assign(facts, { failedWith: (why.said.split(' | ').find((part) => part.startsWith(failed)) ?? '').slice(failed.length) });
    // It cost her nothing, the ledger holds nothing of it, and the rest is still hers: unspent, and the service has no order.
    expect([await s.ledger.balance(bob.address), s.sent()]).toEqual([lamports, sentBefore]);
    const still = await paid(bob, s.ledger, s.config, launched.mint, { own: [made] });
    expect(still.notes.map((note) => [note.asset, note.amount, note.spent])).toEqual(held.notes.map((note) => [note.asset, note.amount, note.spent]));
    const status = await s.operator.status();
    expect([status.orders, status.unread]).toEqual([0n, 0n]);
    count.refused += 1;
    reached = 9;
  }, 600_000);

  it('takes half of what the sale brought out of the pool, to the seller\'s own address: one transaction that she alone signs; the lamports are hers on the ledger, and the rest is a note of hers again', async () => {
    const s = cameAfter(9);
    if (!launched || !sale) return;
    const bob = s.wallet('bob', 'own');
    const held = await paid(bob, s.ledger, s.config, launched.mint, { own: [sale.signature] });
    const brought = held.notes.find((note) => note.asset !== launched?.mint && !note.spent);
    if (!brought) throw new Error('what the sale brought is not among her notes');
    expect([brought.asset, brought.amount]).toEqual([SOL_MINT, facts.got]);
    const lamports = brought.amount / 2n;
    const done = await takenOut(s, 'exit_of_bob', bob, brought, lamports, bob.address);
    expect([done.lamports, done.to, done.rest]).toEqual([lamports, bob.address, brought.amount - lamports]);
    // Told which transactions were hers, she finds the note spent and the rest hers again, made by this one.
    const told = await paid(bob, s.ledger, s.config, launched.mint, { own: [sale.signature, done.signature] });
    expect(told.notes.filter((note) => note.asset === SOL_MINT).map((note) => [note.amount, note.spent, note.signature === done.signature, note.paidBack])).toEqual([[brought.amount, true, false, false], [brought.amount - lamports, false, true, false]]);
    expect(told.lamports).toBe(brought.amount - lamports);
    // Nobody else finds anything in it.
    for (const who of ['alice', 'carol']) {
      const other = await paid(s.wallet(who, 'own'), s.ledger, s.config, launched.mint, { own: [done.signature] });
      expect(other.notes.some((note) => note.signature === done.signature), who).toBe(false);
    }
    const rest = told.notes.find((note) => note.signature === done.signature);
    if (!rest) return;
    found('bob', [rest]);
    count.found += 1;
    reached = 10;
  }, 600_000);

  it('takes the rest out whole, to an address that held nothing: no note is made, and the address holds exactly what left the pool', async () => {
    const s = cameAfter(10);
    const first = exits[0];
    if (!launched || !sale || !first) return;
    const bob = s.wallet('bob', 'own');
    const own = [sale.signature, first.signature];
    const held = await paid(bob, s.ledger, s.config, launched.mint, { own });
    const rest = held.notes.find((note) => note.signature === first.signature);
    if (!rest) throw new Error('the rest of what the sale brought is not among her notes');
    expect([await s.ledger.balance(EMPTY), rest.amount, rest.spent]).toEqual([0n, first.rest, false]);
    const done = await takenOut(s, 'exit_whole_of_bob', bob, rest, rest.amount, EMPTY);
    expect([done.lamports, done.to, done.rest, await s.ledger.balance(EMPTY)]).toEqual([rest.amount, EMPTY, 0n, rest.amount]);
    // Nothing is left of what the sale brought: both notes are spent, and this transaction made none.
    const told = await paid(bob, s.ledger, s.config, launched.mint, { own: [...own, done.signature] });
    expect(told.notes.filter((note) => note.asset === SOL_MINT).map((note) => [note.amount, note.spent])).toEqual([[facts.got, true], [rest.amount, true]]);
    expect([told.lamports, told.notes.some((note) => note.signature === done.signature)]).toEqual([0n, false]);
    reached = 11;
  }, 600_000);

  it('lets nobody who carries the transaction change how many lamports leave or where they go: the pool\'s program fails both, and then the order that was paid back is taken out as it was proved', async () => {
    const s = cameAfter(11);
    if (!launched) return;
    const stranger = s.wallet('stranger', 'own');
    const held = await paid(stranger, s.ledger, s.config, launched.mint);
    const back = held.notes.find((note) => note.paidBack && !note.spent);
    if (!back) throw new Error('the order that was paid back is not among his notes');
    expect([back.asset, back.amount]).toEqual([SOL_MINT, 1_000_000_000n]);
    const half = back.amount / 2n;
    const lamports = await s.ledger.balance(stranger.address);
    const sentBefore = s.sent();
    // Something between the wallet and the ledger that changes the transaction after it was proved, and before it
    // is signed for the ledger: whoever pays for a transaction can do that, and so can the software of a wallet.
    const between = (change: (message: Uint8Array) => Uint8Array): EngineWallet => ({
      ...stranger,
      sign: (unsigned) => stranger.sign({ ...unsigned, messageBytes: change(Uint8Array.from(unsigned.messageBytes)) } as never),
    });
    const said: string[] = [];
    const tries: [string, EngineWallet][] = [
      // One lamport more than was proved: the eight bytes of the amount stand once in the transaction.
      ['one lamport more', between((message) => replaced(message, u64(half), u64(half + 1n)))],
      // Another address than was proved: the address stands once among the accounts of the transaction.
      ['another address', between((message) => replaced(message, encode.encode(OTHER), encode.encode(THIEF)))],
    ];
    for (const [what, wallet] of tries) {
      const answer = await takeOut(wallet, s.ledger, s.config, back, half, OTHER, {}, s.spend()).then(() => null, (error: unknown) => error);
      expect(answer, `${what}: such a transaction must not get through`).toBeInstanceOf(FlowError);
      const why = answer as FlowError;
      // The node ran the transaction before it would send it on, and the pool's program failed it there.
      expect([why.code, why.step], `${what}: ${why.said}`).toEqual(['NOT_SENT', 'exit']);
      const failed = `Program ${POOL} failed: `;
      expect(why.said, what).toContain(failed);
      said.push((why.said.split(' | ').find((part) => part.startsWith(failed)) ?? '').slice(failed.length));
      // Nothing left the pool and nothing was sent: neither address holds a lamport, and the note is still his.
      expect([await s.ledger.balance(stranger.address), await s.ledger.balance(OTHER), await s.ledger.balance(THIEF), s.sent()], what).toEqual([lamports, 0n, 0n, sentBefore]);
      const still = await paid(stranger, s.ledger, s.config, launched.mint);
      expect(still.notes.map((note) => [note.amount, note.spent]), what).toEqual(held.notes.map((note) => [note.amount, note.spent]));
      count.changed += 1;
    }
    Object.assign(facts, { changedSaid: said });
    // As it was proved, it gets through: the whole order, to the wallet it came from.
    const done = await takenOut(s, 'exit_of_the_order_paid_back', stranger, back, back.amount, stranger.address);
    expect([done.lamports, done.rest]).toEqual([back.amount, 0n]);
    const told = await paid(stranger, s.ledger, s.config, launched.mint, { own: [done.signature] });
    expect(told.notes.map((note) => [note.amount, note.spent, note.paidBack])).toEqual([[back.amount, true, true]]);
    reached = 12;
  }, 600_000);

  it('takes a creator\'s fees out of the pool, to her own address', async () => {
    const s = cameAfter(12);
    if (!launched) return;
    const alice = s.wallet('alice', 'own');
    const held = await paid(alice, s.ledger, s.config, launched.mint);
    const fees = held.notes.find((note) => note.asset === SOL_MINT && !note.spent);
    if (!fees) throw new Error('the creator\'s fees are not among her notes');
    expect(held.notes.length).toBe(1);
    Object.assign(facts, { fees: fees.amount });
    const done = await takenOut(s, 'exit_of_the_fees', alice, fees, fees.amount, alice.address);
    expect([done.lamports, done.rest]).toEqual([fees.amount, 0n]);
    const told = await paid(alice, s.ledger, s.config, launched.mint, { own: [done.signature] });
    expect([told.notes.map((note) => [note.amount, note.spent]), told.lamports]).toEqual([[[fees.amount, true]], 0n]);
    reached = 13;
  }, 600_000);

  it('does both for a wallet that holds only what a wallet extension gives a page: it sells its whole note, the service fills the order, and it takes out all that the sale brought', async () => {
    const s = cameAfter(13);
    if (!launched) return;
    const carol = s.wallet('carol', 'extension');
    const before = await paid(carol, s.ledger, s.config, launched.mint);
    expect(before.notes.map((note) => [note.asset, note.spent])).toEqual([[launched.mint, false]]);
    const note = before.notes[0];
    if (!note) return;
    const view = viewOf(state);
    expect(await shown(s, launched.mint, (v) => v === view.valuation)).toBe(view.valuation);
    const own = quoteOfView(view, BPS, 'sell', note.amount, LEAST_FEE);
    expect(own.quoted).toBe(true);
    if (!own.quoted) return;
    const sold = await sell(carol, s.ledger, s.site, s.config, launched.mint, note, note.amount, { toleranceBps: 300, goodForSlots: 750n }, s.spend()).catch((error: unknown) => {
      throw new Error(`the sale did not get through: ${error instanceof FlowError ? `${error.code} at ${error.step}: ${error.message} What was said: ${error.said || 'nothing more'}` : String(error)}`);
    });
    await s.seen('sale_of_carol', sold.signature);
    keep('sale_of_carol', 'carol', sold);
    count.sales += 1;
    expect([sold.estimate, sold.amount, sold.rest]).toEqual([own, note.amount, 0n]);
    // The whole note went into the order: the sale made no note for her.
    const told = await paid(carol, s.ledger, s.config, launched.mint, { own: [sold.signature] });
    expect(told.notes.map((one) => [one.asset, one.amount, one.spent])).toEqual([[launched.mint, note.amount, true]]);
    const filled = fill(state, BPS, 'sell', note.amount, sold.terms.limit);
    expect(filled, 'the true price is within the limit').not.toBeNull();
    if (!filled) return;
    const turn = await s.operator.work();
    expect(turn, 'what the service said of its turn').toMatch(/(^| )delivered=fill-/);
    count.sold += 1;
    state = filled.next;
    expect(await shown(s, launched.mint, (v) => v !== view.valuation)).toBe(viewOf(state).valuation);
    expect(viewOf(state).valuation).toBeLessThan(view.valuation);
    // She finds the SOL, for what this repository computes the fill to give, and takes all of it out.
    const after = await paid(carol, s.ledger, s.config, launched.mint, { own: [sold.signature] });
    expect(after.notes.map((one) => [one.asset, one.amount, one.spent])).toEqual([[launched.mint, note.amount, true], [SOL_MINT, filled.out, false]]);
    const brought = after.notes[1];
    if (!brought) return;
    found('carol', [brought]);
    count.found += 1;
    const done = await takenOut(s, 'exit_of_carol', carol, brought, brought.amount, carol.address);
    expect([done.lamports, done.rest]).toEqual([filled.out, 0n]);
    const last = await paid(carol, s.ledger, s.config, launched.mint, { own: [sold.signature, done.signature] });
    expect([last.notes.map((one) => [one.asset, one.spent]), last.tokens, last.lamports]).toEqual([[[launched.mint, true], [SOL_MINT, true]], 0n, 0n]);
    Object.assign(facts, { soldWhole: note.amount, gotWhole: filled.out });
    const status = await s.operator.status();
    expect([status.orders, status.unread]).toEqual([0n, 0n]);
    reached = 14;
  }, 600_000);

  it('sells half of what the first buyer has left, and buys again with half of what that brings, from inside the pool: an order to buy made of her note of SOL, which the service fills; no lamport of it stands on the ledger', async () => {
    const s = cameAfter(14);
    if (!launched || !sale) return;
    const bob = s.wallet('bob', 'own');
    // Her own transactions so far: the sale, and the two that took out what it brought.
    for (const exit of exits.slice(0, 2)) ownOfBob.push(exit.signature);
    const start = await paid(bob, s.ledger, s.config, launched.mint, { own: ownOfBob });
    const left = start.notes.filter((note) => !note.spent);
    expect(left.map((note) => [note.asset, note.amount])).toEqual([[launched.mint, sale.rest]]);
    const rest = left[0];
    if (!rest) return;
    // A sale again, of half of it.
    let view = viewOf(state);
    expect(await shown(s, launched.mint, (v) => v === view.valuation)).toBe(view.valuation);
    const amount = rest.amount / 2n;
    const sold = await sell(bob, s.ledger, s.site, s.config, launched.mint, rest, amount, { toleranceBps: 300, goodForSlots: 750n }, s.spend()).catch((error: unknown) => {
      throw new Error(`the sale did not get through: ${error instanceof FlowError ? `${error.code} at ${error.step}: ${error.message} What was said: ${error.said || 'nothing more'}` : String(error)}`);
    });
    await s.seen('sale_again_of_bob', sold.signature);
    keep('sale_again_of_bob', 'bob', sold);
    ownOfBob.push(sold.signature);
    const soldFor = fill(state, BPS, 'sell', amount, sold.terms.limit);
    expect(soldFor, 'the true price is within the limit').not.toBeNull();
    if (!soldFor) return;
    expect(await s.operator.work(), 'what the service said of its turn').toMatch(/(^| )delivered=fill-/);
    state = soldFor.next;
    expect(await shown(s, launched.mint, (v) => v !== view.valuation)).toBe(viewOf(state).valuation);
    const afterSale = await paid(bob, s.ledger, s.config, launched.mint, { own: ownOfBob });
    const unspent = afterSale.notes.filter((note) => !note.spent);
    expect(unspent.map((note) => [note.asset, note.amount])).toEqual([[launched.mint, rest.amount - amount], [SOL_MINT, soldFor.out]]);
    const [stillHers, brought] = unspent;
    if (!stillHers || !brought) return;
    found('bob', [stillHers, brought]);
    count.found += 2;
    // A purchase from inside the pool, with half of what the sale brought. This site says what the lamports would
    // buy, as for any purchase, and the limit is that estimate and a tolerance.
    view = viewOf(state);
    const lamports = brought.amount / 2n;
    const own = quoteOfView(view, BPS, 'buy', lamports, LEAST_FEE);
    expect(own.quoted).toBe(true);
    if (!own.quoted) return;
    const before = await s.ledger.balance(bob.address);
    const sentBefore = s.sent();
    const bought = await buyWithNote(bob, s.ledger, s.site, s.config, launched.mint, brought, lamports, { toleranceBps: 300, goodForSlots: 750n }, s.spend()).catch((error: unknown) => {
      throw new Error(`the purchase from inside the pool did not get through: ${error instanceof FlowError ? `${error.code} at ${error.step}: ${error.message} What was said: ${error.said || 'nothing more'}` : String(error)}`);
    });
    await s.seen('purchase_with_a_note_of_bob', bought.signature);
    const order = keep('purchase_with_a_note_of_bob', 'bob', bought);
    ownOfBob.push(bought.signature);
    count.inside += 1;
    expect(bought.estimate).toEqual(own);
    expect([bought.terms.side, bought.terms.limit, Buffer.from(bought.terms.pay.toBytes()).toString('hex'), bought.lamports, bought.rest]).toEqual(['buy', limitWithTolerance('buy', own.price, 300), Buffer.from(bob.shielded.toBytes()).toString('hex'), lamports, brought.amount - lamports]);
    // One instruction of one transaction, within the units an order made of a note asks for. All it cost her wallet
    // is the fee of the transaction and what the pool takes for a transaction of a ring: the order was paid from
    // the note, and no lamport of it stood on the ledger.
    const sent = await s.transaction(bought.signature);
    expect([sent.instructions, s.sent()]).toEqual([1, sentBefore + 1]);
    expect(sent.unitsConsumed).toBeLessThan(BigInt(COMPUTE_UNITS.ownNotes));
    const cost = before - (await s.ledger.balance(bob.address));
    expect(cost).toBe(sent.fee + 5_000n);
    // Nothing paid the order yet, and it can still be filled.
    expect((await whatBecame(s.ledger, s.config, launched.mint, [order])).fates).toEqual([{ state: 'waiting' }]);
    // The note of SOL is spent, and the rest of it is hers again, made by that transaction.
    const told = await paid(bob, s.ledger, s.config, launched.mint, { own: ownOfBob });
    const restOfIt = told.notes.find((note) => note.signature === bought.signature);
    expect([told.notes.find((note) => note.hash === brought.hash)?.spent, restOfIt?.asset, restOfIt?.amount, restOfIt?.spent]).toEqual([true, SOL_MINT, brought.amount - lamports, false]);
    // The service fills it, at the market's true price, which the limit allows; and the price moves up.
    const filled = fill(state, BPS, 'buy', lamports, bought.terms.limit);
    expect(filled, 'the true price is within the limit').not.toBeNull();
    if (!filled || !restOfIt) return;
    expect(await s.operator.work(), 'what the service said of its turn').toMatch(/(^| )delivered=fill-/);
    count.insideFilled += 1;
    state = filled.next;
    expect(await shown(s, launched.mint, (v) => v !== view.valuation)).toBe(viewOf(state).valuation);
    expect(viewOf(state).valuation).toBeGreaterThan(view.valuation);
    // She finds what it bought: one more note of the token, for what this repository computes the fill to give, and
    // no lamports back.
    const after = await paid(bob, s.ledger, s.config, launched.mint, { own: ownOfBob });
    expect(filled.change).toBe(0n);
    expect(after.notes.filter((note) => !note.spent).map((note) => [note.asset, note.amount])).toEqual([[launched.mint, rest.amount - amount], [SOL_MINT, brought.amount - lamports], [launched.mint, filled.out]]);
    expect([after.tokens, after.lamports]).toEqual([rest.amount - amount + filled.out, brought.amount - lamports]);
    const tokens = after.notes.find((note) => !note.spent && note.asset === launched?.mint && note.amount === filled.out && note.slot > bought.slot);
    if (!tokens) throw new Error('what the purchase bought is not among her notes');
    found('bob', [restOfIt, tokens]);
    count.found += 2;
    Object.assign(facts, { soldAgain: amount, gotAgain: soldFor.out, spentInside: lamports, restInside: brought.amount - lamports, boughtInside: filled.out, insideUnits: sent.unitsConsumed, insideCost: cost });
    const status = await s.operator.status();
    expect([status.orders, status.unread]).toEqual([0n, 0n]);
    reached = 15;
  }, 600_000);

  it('says of every order what became of it, by the tags of its payment alone: filled or paid back, in the transaction in which its maker found what it was paid', async () => {
    const s = cameAfter(15);
    if (!launched) return;
    // Seven orders: three public ones, two sales, and the sale and the purchase from inside the pool.
    expect(kept.map((one) => one.name)).toEqual(['order_of_bob', 'order_of_carol', 'order_left_alone', 'sale_of_bob', 'sale_of_carol', 'sale_again_of_bob', 'purchase_with_a_note_of_bob']);
    const became = await whatBecame(s.ledger, s.config, launched.mint, kept.map((one) => one.order));
    expect(became.more).toBe(false);
    expect(became.fates.map((fate) => fate.state)).toEqual(['filled', 'filled', 'paid_back', 'filled', 'filled', 'filled', 'filled']);
    // What each maker finds with her own viewing key, in all she was paid: the notes at the places a fate names are
    // hers, of the transaction it names, and an order paid back says so of its note.
    // (A payment is a transaction of the market, so the market's own history holds it: nothing else has to be named.)
    const mine = new Map<string, readonly MarketNote[]>();
    for (const [who, kind] of [['bob', 'own'], ['carol', 'extension'], ['stranger', 'own']] as const) mine.set(who, (await paid(s.wallet(who, kind), s.ledger, s.config, launched.mint)).notes);
    const seen = new Set<string>();
    kept.forEach(({ name, who, slot, order }, i) => {
      const fate = became.fates[i];
      if (!fate || !('signature' in fate)) throw new Error(`${name}: nothing paid it`);
      const hers = (mine.get(who) ?? []).filter((note) => note.signature === fate.signature);
      expect([fate.leaves.length, hers.map((note) => note.leaf), hers.every((note) => note.paidBack === (fate.state === 'paid_back'))], name).toEqual([1, fate.leaves, true]);
      // No two orders were paid by one transaction: each delivery of the service pays one.
      expect(seen.has(fate.signature), name).toBe(false);
      seen.add(fate.signature);
      // The order landed before it was paid.
      expect(fate.slot, name).toBeGreaterThan(slot);
      if (FATES) appendFileSync(FATES, `${name}\t${fate.state}\t${fate.signature}\t${fate.slot}\t${fate.leaves.join(',')}\t${Buffer.from(termsBytes(order.terms)).toString('hex')}\t${Buffer.from(order.terms.pay.toBytes()).toString('hex')}\t${Buffer.from(order.note).toString('hex')}\n`);
      count.fates += 1;
    });
    // Read one page back only, the reading says that it stopped there.
    const newest = await whatBecame(s.ledger, s.config, launched.mint, kept.map((one) => one.order), { pages: 1 });
    expect([newest.transactions, newest.more]).toEqual([HISTORY_PAGE, true]);
    // An order nobody made has no fate: nothing on the ledger carries a tag of it.
    const never = { terms: { ...(kept[0]?.order.terms ?? leftAlone?.terms), nonce: 1n }, note: kept[0]?.order.note ?? new Uint8Array(32) } as KeptTerms;
    expect((await whatBecame(s.ledger, s.config, launched.mint, [never])).fates).toEqual([{ state: 'waiting' }]);
    Object.assign(facts, { filledOrders: became.fates.filter((fate) => fate.state === 'filled').length, paidBackOrders: became.fates.filter((fate) => fate.state === 'paid_back').length });
    reached = 16;
  }, 600_000);

  it('lets no token out of the pool in the open: a transaction of the first buyer\'s own note that would pay half of it to her token account, stated and signed with the pool\'s SDK alone, is failed by the engine\'s program; nothing is sent, and nothing left', async () => {
    const s = cameAfter(16);
    if (!launched) return;
    const bob = s.wallet('bob', 'own');
    // What she holds: notes of the token in the engine's ring. She takes the first.
    const held = await paid(bob, s.ledger, s.config, launched.mint, { own: ownOfBob });
    const note = held.notes.find((one) => one.asset === launched?.mint && !one.spent && one.ring === s.program);
    if (!note) throw new Error('the first buyer holds no note of the token');
    const amount = note.amount / 2n;
    // Every unit of the token is in the pool's account for it, and she has no token account.
    const vault = await poolTokenAccount(launched.mint);
    const hers = ownTokenAccount(bob.address, launched.mint);
    expect([amountOf(await s.data(vault)), await s.data(hers)]).toEqual([SUPPLY, undefined]);
    const way = await tokenInTheOpen({ wallet: bob, program: s.program, note, number: held.number, amount, proofs: s.spend().proofs });
    // Two instructions: the one that makes her token account, and the one for the engine's door.
    expect([way.instructions.length, way.door.programAddress, way.door.data?.[0]]).toEqual([2, s.program, 3]);
    await refusedByTheEngine(s, 'token_in_the_open', bob, way, TOKEN_IN_THE_OPEN);
    // Nothing left: the pool's account holds the whole supply, no token account was made, and her notes are as they were.
    expect([amountOf(await s.data(vault)), await s.data(hers)]).toEqual([SUPPLY, undefined]);
    const still = await paid(bob, s.ledger, s.config, launched.mint, { own: ownOfBob });
    expect(still.notes.map((one) => [one.asset, one.amount, one.spent, one.leaf])).toEqual(held.notes.map((one) => [one.asset, one.amount, one.spent, one.leaf]));
    Object.assign(facts, { triedOut: amount });
    reached = 17;
  }, 600_000);

  it('lets no token out of the engine\'s ring without anything in the open either: a transaction that would make half of the same note a note of the pool\'s default ring, for another wallet, is failed by the engine\'s program; nothing is sent, and nobody finds anything', async () => {
    const s = cameAfter(17);
    if (!launched) return;
    const bob = s.wallet('bob', 'own');
    const other = s.wallet('carol', 'own');
    const held = await paid(bob, s.ledger, s.config, launched.mint, { own: ownOfBob });
    const note = held.notes.find((one) => one.asset === launched?.mint && !one.spent && one.ring === s.program);
    if (!note) throw new Error('the first buyer holds no note of the token');
    const amount = note.amount / 2n;
    const before = await paid(other, s.ledger, s.config, launched.mint);
    const way = await noteOfTheDefaultRing({ wallet: bob, program: s.program, note, number: held.number, amount, proofs: s.spend().proofs }, other.shielded);
    // One instruction, for the engine's door, and nothing in it that moves in the open.
    expect([way.instructions.length, way.door.programAddress, way.door.data?.[0]]).toEqual([1, s.program, 3]);
    await refusedByTheEngine(s, 'note_of_the_default_ring', bob, way, NOTE_OF_THE_DEFAULT_RING);
    // Her notes are as they were, the other wallet finds nothing new, and the pool's account holds the whole supply.
    const still = await paid(bob, s.ledger, s.config, launched.mint, { own: ownOfBob });
    expect(still.notes.map((one) => [one.asset, one.amount, one.spent, one.leaf])).toEqual(held.notes.map((one) => [one.asset, one.amount, one.spent, one.leaf]));
    const after = await paid(other, s.ledger, s.config, launched.mint);
    expect([after.notes.length, after.transactions]).toEqual([before.notes.length, before.transactions]);
    expect(amountOf(await s.data(await poolTokenAccount(launched.mint)))).toBe(SUPPLY);
    Object.assign(facts, { triedAway: amount });
    reached = 18;
  }, 600_000);

  it('takes a launch up again from its token, and opens nothing twice', async () => {
    const s = cameAfter(18);
    if (!launched) return;
    const creator = s.wallet('relayer', 'extension');
    // A launch that stopped after its first transaction: the token is there, and the pool has its account for it.
    const made = await launchMintInstructions(creator.address, drawMintSeed(), await s.ledger.rent(MINT_BYTES));
    const token = await land(creator, s.ledger, 'token', [...made.instructions, await poolAccountInstruction(creator.address, made.mint)], COMPUTE_UNITS.mint + COMPUTE_UNITS.poolAccount);
    await s.seen('token_of_the_second', token.signature);
    expect(readLaunchMint((await s.data(made.mint)) ?? new Uint8Array())).toEqual({ ready: true, authority: creator.address });
    // Somebody else cannot take it up: the mint is not hers.
    await expect(launch(s.wallet('carol', 'own'), s.ledger, s.site, s.config, { name: 'Not Mine', symbol: 'NOPE', link: '', bps: 200 }, { mint: made.mint })).rejects.toMatchObject({ code: 'NOT_THIS_CREATORS_MINT' });
    const second = await launch(creator, s.ledger, s.site, s.config, { name: 'Second Launch', symbol: 'SECOND', link: '', bps: 200 }, { mint: made.mint });
    expect([second.mint, second.signatures.token, second.registered]).toEqual([made.mint, '', true]);
    await s.seen('market_of_the_second', second.signatures.market);
    await s.seen('opening_of_the_second', second.signatures.opening);
    count.launches += 1;
    expect(decodeSplAssetRegistry((await s.data(await getSplAssetRegistryAddress(made.mint))) ?? new Uint8Array()).assetId).toBe(6n);
    expect(amountOf(await s.data(await poolAccountAddress(made.mint)))).toBe(SUPPLY);
    expect(await shown(s, made.mint, (v) => v !== null)).toBe(START_VALUATION);
    // A market that is open is not opened again, whoever asks.
    const again = await openMarket(creator, s.ledger, s.site, made.mint).catch((error: unknown) => error);
    expect(again).toBeInstanceOf(FlowError);
    expect((again as FlowError).code).toBe('NOT_OPENED');
    const status = await s.operator.status();
    expect([status.markets, status.open, status.orders]).toEqual([2n, 2n, 0n]);
    // The second market has paid nobody: its creator reads its creation and its opening, under the pool's number 6.
    const ofTheSecond = await paid(creator, s.ledger, s.config, made.mint);
    expect([ofTheSecond.notes.length, ofTheSecond.number, ofTheSecond.transactions, ofTheSecond.more]).toEqual([0, 6n, 2, false]);
    count.foundNothing += 1;
    // A wallet that cannot read is told so, and a token the pool has not taken in has no notes to read.
    await expect(paid({}, s.ledger, s.config, launched.mint)).rejects.toMatchObject({ code: 'NO_KEYS' });
    await expect(paid(creator, s.ledger, s.config, s.program)).rejects.toMatchObject({ code: 'NO_POOL' });
    const units = [...facts.exitUnits].sort((a, b) => (a < b ? -1 : a > b ? 1 : 0));
    expect([count.exits, count.changed, count.sales, count.sold, new Set(facts.exitCost).size, count.inside, count.insideFilled, count.fates, count.keptIn]).toEqual([5, 2, 2, 2, 1, 1, 1, 7, 2]);
    expect(facts.out.reduce((sum, one) => sum + one, 0n)).toBe(facts.got + 1_000_000_000n + facts.fees + facts.gotWhole);
    console.log(`flows: ${s.sent()} transactions confirmed on the local validator, none failed: 2 launches from nothing (a token in 5 instructions, a market with its supply in 2, an opening; the second taken up from its token), ${count.orders} public orders (${count.fills} filled, one by a wallet of each kind; ${count.left} left alone because the market's true price was above its limit, and paid back by the service when its last slot had passed: ${count.paidBack}), ${count.claims} fee ledger paid, ${count.sales} orders made of notes (a sale of ${facts.sold} base units, half of what a purchase bought, by a wallet of this site's own kind: stated and signed by the wallet that held the note; ${PROVER === STAND_IN_PROVER ? 'no prover made a proof of it: the pool of this ledger takes the hash of the statement in place of one' : `its proof was made by the pool's prover at ${PROVER}`}; it took ${facts.saleUnits} of ${COMPUTE_UNITS.ownNotes} units and cost the wallet ${facts.saleCost} lamports; the service filled it for ${facts.got} lamports; ${count.refused} more sale, of the rest, was handed on with one bit turned in what it carries for a proof: the pool's program failed it when the node tried it (${facts.failedWith}), nothing was sent, and it cost nothing; and a sale of a whole note, ${facts.soldWhole} base units, by a wallet that holds only what a wallet extension gives a page, which the service filled for ${facts.gotWhole} lamports: ${count.sold} filled), ${count.exits} transactions that took lamports out of the pool through the same door, each proved as the sales were (${facts.out.join(', ')} lamports: half of what the first sale brought to the seller's own address, the rest of it whole to an address that held nothing, the order that was paid back, the creator's fees, and all that the second sale brought, these three to the wallet's own address; together ${facts.out.reduce((sum, one) => sum + one, 0n)} lamports, every lamport the market paid these wallets in notes; they took ${units[0]} to ${units[units.length - 1]} of ${COMPUTE_UNITS.exit} units, and each cost its wallet ${facts.exitCost[0]} lamports; ${count.changed} more were changed after they were proved, one to take a lamport more and one to pay another address: the pool's program failed both when the node tried them (${facts.changedSaid.join('; ')}), and nothing left the pool); then, from inside the pool, ${count.inside} more sale and ${count.inside} purchase by the first buyer: she sold ${facts.soldAgain} base units, half of what she had left, which the service filled for ${facts.gotAgain} lamports, and bought again with ${facts.spentInside} of those lamports, in an order to buy made of that note of SOL and proved as the sales were (it took ${facts.insideUnits} of ${COMPUTE_UNITS.ownNotes} units and cost her wallet ${facts.insideCost} lamports; no lamport of the order stood on the ledger), which the service filled for ${facts.boughtInside} base units: ${count.insideFilled} filled; the rest of that note, ${facts.restInside} lamports, is still a note of hers; ${count.fates} orders were told what became of them by the tags the service publishes what it pays under, and by nothing else: ${facts.filledOrders} filled and ${facts.paidBackOrders} paid back, each in the transaction in which its maker found what it was paid, and one that was left alone read as waiting, then as lapsed, before it was paid back; ${count.keptIn} transactions that would have taken the token out of the engine's ring were stated and signed by the first buyer with the pool's SDK alone, ${facts.keptInProved} of them with a proof ${PROVER === STAND_IN_PROVER ? 'in the place of which this ledger takes the hash of the statement' : `made by the pool's prover at ${PROVER}`}: one to pay ${facts.triedOut} base units of a note of hers in the open, to her own token account, and one to make ${facts.triedAway} base units of it a note of the pool's default ring for another wallet, with nothing in the open; the engine's program failed both when the node tried them (${facts.keptInSaid.join('; ')}), nothing was sent, no token account was made, and the pool's account for the token holds the whole supply; a launch cost its creator ${facts.cost} lamports; of the units it asked for it used ${facts.tokenUnits} of ${COMPUTE_UNITS.mint + COMPUTE_UNITS.poolAccount} for the token, ${facts.marketUnits} of ${COMPUTE_UNITS.createMarket + COMPUTE_UNITS.deposit} for the market and its supply, ${facts.openingUnits} of ${COMPUTE_UNITS.opening} for the opening; the pool numbered the two tokens 5 and 6, and the service paid in notes that name the first by its number; ${count.found} notes were read from the ledger by the wallets they are for, with the pool's SDK, each wallet with its own viewing key (2 that purchases bought, 1 of a creator's fees, 1 order paid back, the rest of the note that was sold from and what that sale brought, the rest of what was taken out by half, what the second sale brought, and from inside the pool the rest of the note that was sold from again, what that sale brought, the rest of the note the purchase was made of, and what the purchase bought), and ${count.foundNothing} readings by wallets that were paid nothing found nothing; left as the ring made them, the same transactions held nothing for anybody`);
    reached = 19;
  }, 600_000);
});

if (!ALL) describe('a launch from nothing, a purchase and a creator\'s fees, on a ledger', () => {
  it.skip(NOT_ALL, () => {});
});
V62B_FILE_29
mkdir -p "$C/repo/shared/src/ghost-engine"
cat > "$C/repo/shared/src/ghost-engine/notes.ts" <<'V62B_FILE_30'
/**
 * What a wallet was paid at the GHOST engine: its notes, read from the
 * ledger with the shielded pool's own SDK.
 *
 * A market pays in notes of the shielded pool: what an order bought, its
 * change, an order paid back, a creator's share of the fees. Each is an
 * output of a transaction of the engine's ring. An order that was not filled
 * by its last slot is paid back by the service, or by its maker: either way
 * through the engine's refund door, which this file tells from the other.
 * An output of that ring does not name its recipient. Where the pool's own
 * encoding carries the recipient's viewing key in the clear, the engine
 * writes the transaction's key, and the tag it publishes with an output is
 * one that only the service and whoever is paid can compute. So a wallet of
 * the pool's own making, and an indexer that serves such wallets, shows none
 * of these notes. A wallet for the engine does three things:
 *
 *   1. it gets the transactions it may have been paid in, from any node;
 *   2. it marks every output of them as one to try: the tag the pool's SDK
 *      looks a wallet's outputs up by, and its own viewing key where the
 *      ring left the recipient out;
 *   3. it hands them to the pool's SDK with the pool's number for each
 *      token. The SDK opens what this wallet's viewing key opens, holds each
 *      note against the commitment the ledger has, and derives the note's
 *      nullifier.
 *
 * This file is steps 2 and 3, and the reading of a transaction that step 1
 * needs: the pool's instruction as it ran, and the event the pool records
 * beside it, which says where in the pool's tree the outputs went. Nothing
 * here needs a proof, an indexer or the service, and nothing here knows a
 * browser.
 *
 * A note that is found is a note the wallet owns. Whether it is still
 * unspent is said only as far as the transactions that were read go.
 */
import { type Address, getAddressDecoder, getAddressEncoder } from '@solana/kit';
import { InstructionTag } from '@heliuslabs/spr/interface';
import { X25519PublicKey, bytes16, bytes32 } from '@heliuslabs/spr/keypair';
import { ProofInputUtxo, AssetRegistry, type IndexedShieldedTransaction, type ShieldedKeys, Wallet, decryptTransactions } from '@heliuslabs/spr/transaction';

/** One instruction of a transaction as a ledger hands it out: how deep in the calls it ran, 1 for an instruction of the transaction itself. */
export interface LedgerInstruction {
  readonly program: Address;
  readonly accounts: readonly Address[];
  readonly data: Uint8Array;
  readonly stackHeight: number;
}

/** An instruction of a transaction, and every instruction that ran inside it, in the order they ran. */
export interface LedgerInstructionGroup {
  readonly outer: LedgerInstruction;
  readonly inner: readonly LedgerInstruction[];
}

/** A confirmed transaction as a ledger hands it out, with everything it ran. */
export interface LedgerTransaction {
  readonly signature: string;
  readonly slot: bigint;
  /** It failed on the ledger: nothing it ran changed anything. */
  readonly failed: boolean;
  readonly groups: readonly LedgerInstructionGroup[];
}

const decodeAddress = getAddressDecoder();
const encodeAddress = getAddressEncoder();
const hex = (bytes: Uint8Array): string => Array.from(bytes, (b) => b.toString(16).padStart(2, '0')).join('');

/** Reads bytes in order and throws a `RangeError` where they end early or are not what they have to be. */
class Reader {
  #at = 0;
  constructor(private readonly bytes: Uint8Array) {}
  take(length: number): Uint8Array {
    if (!Number.isInteger(length) || length < 0 || this.#at + length > this.bytes.length) throw new RangeError('the bytes end early');
    const out = this.bytes.subarray(this.#at, this.#at + length);
    this.#at += length;
    return out;
  }
  u8(): number {
    return this.take(1)[0] ?? 0;
  }
  u16(): number {
    const b = this.take(2);
    return (b[0] ?? 0) | ((b[1] ?? 0) << 8);
  }
  u32(): number {
    const b = this.take(4);
    return ((b[0] ?? 0) | ((b[1] ?? 0) << 8) | ((b[2] ?? 0) << 16)) + (b[3] ?? 0) * 0x1000000;
  }
  u64(): bigint {
    const b = this.take(8);
    return new DataView(b.buffer, b.byteOffset, 8).getBigUint64(0, true);
  }
  /** One byte that is 0 or 1. */
  flag(): boolean {
    const byte = this.u8();
    if (byte > 1) throw new RangeError('a flag is 0 or 1');
    return byte === 1;
  }
  done(): boolean {
    return this.#at === this.bytes.length;
  }
}

/** What the pool takes for outputs, legs and trees in one transaction, at most. */
const MAX_OUTPUTS = 16;
const MAX_LEGS = 32;
const MAX_TREES = 2;
/**
 * The bytes that follow the three counts of a circuit's name, by the kind the name begins with: nothing, the data
 * of a proof with a hidden owner (97), of one with a key in the clear (96), and a cache selection (40) after either.
 */
const CIRCUIT_BYTES: readonly number[] = [0, 0, 0, 97, 40, 40, 137, 96, 136];
const PROOF_BYTES = 192;

/** The pool's instructions that spend notes and make new ones with a proof: by a wallet, by a ring, by a ring's authority. */
const TRANSACTS: readonly number[] = [InstructionTag.transact, InstructionTag.ringTransact, InstructionTag.ringAuthorityTransact];

/** One output of a transact as the pool published it. */
export interface PublishedOutput {
  /** The commitment the pool appended to its tree. */
  readonly hash: Uint8Array;
  /** The tag the instruction published with it. */
  readonly tag: Uint8Array;
  /** What the instruction published for whoever can open it: nothing, where another output's bytes cover this one. */
  readonly data: Uint8Array | null;
}

/** What a reader needs of a transact of the pool. */
export interface PoolTransact {
  /** Which of the pool's instructions it is: `InstructionTag.transact`, `.ringTransact` or `.ringAuthorityTransact`. */
  readonly kind: number;
  /** The viewing key of the transaction, 33 bytes, and its salt, 16: every output is encrypted under them. */
  readonly viewingKey: Uint8Array;
  readonly salt: Uint8Array;
  readonly outputs: readonly PublishedOutput[];
  /** Published bytes that belong to no output. */
  readonly messages: readonly { readonly tag: Uint8Array; readonly data: Uint8Array }[];
  /** The nullifiers of the notes it spent, in the order it names them. */
  readonly nullifiers: readonly Uint8Array[];
}

/**
 * Reads the data of an instruction of the pool as a transact, whole: `null`
 * where it is another instruction, or where a byte is not what a transact
 * has there. `accounts` are the instruction's own: an output may name its
 * tag as one of them.
 */
export function readTransact(data: Uint8Array, accounts: readonly Address[]): PoolTransact | null {
  try {
    const r = new Reader(data);
    const kind = r.u8();
    if (!TRANSACTS.includes(kind)) return null;
    r.u64(); // when it expires
    const viewingKey = r.take(33).slice();
    const salt = r.take(16).slice();
    const legs = r.u8();
    if (legs > MAX_LEGS) return null;
    for (let i = 0; i < legs; i++) {
      // What moves in or out in the clear: SOL in, SOL out, a token in, a token out. A token's leg names one byte more.
      const leg = r.u8();
      if (leg > 3) return null;
      r.u64();
      if (leg >= 2) r.u8();
    }
    if (r.flag()) r.take(32);
    if (r.flag()) r.take(32);
    const count = r.u8();
    if (count > MAX_OUTPUTS) return null;
    const outputs: PublishedOutput[] = [];
    for (let i = 0; i < count; i++) {
      const hash = r.take(32).slice();
      const how = r.u8();
      let tag: Uint8Array;
      if (how === 0) tag = r.take(32).slice();
      else if (how === 1) {
        const named = accounts[r.u8()];
        if (named === undefined) return null;
        tag = new Uint8Array(encodeAddress.encode(named));
      } else return null;
      outputs.push({ hash, tag, data: r.flag() ? r.take(r.u16()).slice() : null });
    }
    const messages: { tag: Uint8Array; data: Uint8Array }[] = [];
    const published = r.u8();
    for (let i = 0; i < published; i++) messages.push({ tag: r.take(32).slice(), data: r.take(r.u16()).slice() });
    r.take(32); // the hash of the private part
    const circuit = CIRCUIT_BYTES[r.u16()];
    if (circuit === undefined) return null;
    r.take(3 + circuit);
    r.take(PROOF_BYTES);
    const inputs = r.u8();
    const nullifiers: Uint8Array[] = [];
    for (let i = 0; i < inputs; i++) {
      nullifiers.push(r.take(32).slice());
      if (r.u8() >= MAX_TREES) return null;
    }
    const trees = r.u8();
    if (trees > MAX_TREES) return null;
    r.take(4 * trees);
    return r.done() ? { kind, viewingKey, salt, outputs, messages, nullifiers } : null;
  } catch (error) {
    if (error instanceof RangeError) return null;
    throw error;
  }
}

/** What the pool records beside a transact: what only it could know when the instruction ran. */
export interface TransactEvent {
  /** The tree the outputs were appended to, and the place of the first of them: the others follow it. */
  readonly outputTree: Address;
  readonly firstLeaf: bigint;
}

/** The kind of event the pool records for a transact. */
const TRANSACT_EVENT = 2;

/** Reads the data of the pool's event instruction as the event of a transact: `null` where it is anything else. */
export function readTransactEvent(data: Uint8Array): TransactEvent | null {
  try {
    const r = new Reader(data);
    if (r.u8() !== InstructionTag.emitEvent || r.u8() !== TRANSACT_EVENT) return null;
    const trees = r.u32();
    if (trees > MAX_TREES) return null;
    r.take(40 * trees); // each tree the inputs came from, and where its queue stood
    const outputTree = decodeAddress.decode(r.take(32));
    const firstLeaf = r.u64();
    return r.done() ? { outputTree, firstLeaf } : null;
  } catch (error) {
    if (error instanceof RangeError) return null;
    throw error;
  }
}

/**
 * Who called an inner instruction: the nearest instruction before it that ran one call less deep, or the outer
 * one. `at` is its place among the inner instructions, -1 for the outer one.
 */
function callerOf(group: LedgerInstructionGroup, at: number): { readonly instruction: LedgerInstruction; readonly at: number } | undefined {
  const above = (group.inner[at]?.stackHeight ?? 0) - 1;
  for (let i = at - 1; i >= 0; i--) {
    const earlier = group.inner[i];
    if (earlier !== undefined && earlier.stackHeight === above) return { instruction: earlier, at: i };
  }
  return group.outer.stackHeight === above ? { instruction: group.outer, at: -1 } : undefined;
}

/**
 * Every transact of the pool a transaction ran, as the pool's SDK takes a
 * transaction to read: its outputs with their places in the pool's tree, the
 * key and the salt they are encrypted under, the nullifiers it spent.
 *
 * A transact counts only with the event the pool itself recorded for it: an
 * event instruction of the pool whose direct caller is that transact. Anybody
 * can call the pool's event instruction with bytes of their own making, so
 * one that some other instruction called is passed over. A transaction that
 * failed changed nothing, and yields nothing.
 */
export function shieldedTransactions(transaction: LedgerTransaction, pool: Address): IndexedShieldedTransaction[] {
  if (transaction.failed) return [];
  const out: IndexedShieldedTransaction[] = [];
  for (const group of transaction.groups) {
    group.inner.forEach((instruction, at) => {
      if (instruction.program !== pool || instruction.data[0] !== InstructionTag.emitEvent) return;
      const event = readTransactEvent(instruction.data);
      if (!event) return;
      const caller = callerOf(group, at);
      if (caller === undefined || caller.instruction.program !== pool) return;
      const transact = readTransact(caller.instruction.data, caller.instruction.accounts);
      if (!transact) return;
      // The key every output is encrypted under. Where it is no key, nothing of the transact can be opened.
      let viewingKey: X25519PublicKey;
      try {
        viewingKey = X25519PublicKey.fromBytes(transact.viewingKey);
      } catch {
        return;
      }
      // A ring's transact is called by the ring's program.
      const ring = caller.at < 0 ? undefined : callerOf(group, caller.at)?.instruction.program;
      out.push({
        slot: transaction.slot,
        txSignature: transaction.signature as IndexedShieldedTransaction['txSignature'],
        eventIndex: out.length,
        txViewingPublicKey: viewingKey,
        salt: bytes16(transact.salt),
        outputSlots: transact.outputs.map((output, i) => ({
          viewTag: bytes32(output.tag),
          outputContext: { hash: bytes32(output.hash), tree: event.outputTree, leafIndex: event.firstLeaf + BigInt(i) },
          payload: output.data ?? new Uint8Array(),
        })),
        messages: transact.messages.map((message) => ({ viewTag: bytes32(message.tag), data: message.data })),
        nullifiers: transact.nullifiers.map((nullifier) => bytes32(nullifier)),
        proofless: false,
        ...(transact.kind !== InstructionTag.transact && ring !== undefined ? { ringProgramId: ring } : {}),
      });
    });
  }
  return out;
}

/** Where the pool's own encoding of an encrypted output carries the recipient's viewing key: after one byte, a length and the scheme. */
const KEY_AT = 6;
const KEY_BYTES = 33;
/** The schemes whose outputs carry that key: an output of the pool's own ring, and an output of another ring. */
const KEYED_SCHEMES: readonly number[] = [3, 4];

/** The first byte of an instruction for the engine's refund door: the door whose payload is in a stage, and the door that carries it. */
const REFUND_DOOR: readonly number[] = [9, 25];

/**
 * Whether a transaction went through the engine's refund door: what it paid
 * is an order paid back, whole, to the address the order names. Whoever sent
 * it, the service or the order's maker, the engine's program let it through
 * only after the order's last slot.
 */
export function paidBack(transaction: LedgerTransaction, engine: Address): boolean {
  return !transaction.failed && transaction.groups.some((group) => group.outer.program === engine && REFUND_DOOR.includes(group.outer.data[0] ?? -1));
}

/**
 * An output's bytes with a viewing key written where the ring left the
 * recipient out. Bytes that are not an encrypted output of that shape are
 * handed back as they are. Nothing of the ciphertext is touched: the key in
 * that place decides only whether a reader tries the output.
 */
export function withViewingKey(payload: Uint8Array, key: X25519PublicKey): Uint8Array {
  if (payload.length < KEY_AT + KEY_BYTES || payload[0] !== 1 || !KEYED_SCHEMES.includes(payload[5] ?? -1)) return payload;
  if (new DataView(payload.buffer, payload.byteOffset, payload.byteLength).getUint32(1, true) !== payload.length - 5) return payload;
  const out = Uint8Array.from(payload);
  out.set(key.toBytes(), KEY_AT);
  return out;
}

/** A note of a wallet, as the pool's SDK read it and held it against the ledger's commitment. */
export interface PaidNote {
  /** The mint of its token; the pool's own name for SOL where it is SOL. */
  readonly asset: Address;
  readonly amount: bigint;
  /** The ring it can be spent in: the engine's program, for a note a market paid. Absent for a note of the pool's own ring. */
  readonly ring?: Address;
  /** The transaction that made it, and the slot that transaction landed in. */
  readonly signature: string;
  readonly slot: bigint;
  /** Where it is in the pool's tree, and its commitment there, in hex. */
  readonly leaf: bigint;
  readonly hash: string;
  /** Its nullifier, in hex: what the pool records when it is spent. */
  readonly nullifier: string;
  /** One of the transactions that were read spent it. `false` says nothing of transactions that were not read. */
  readonly spent: boolean;
  /**
   * The note as the pool's SDK takes one to spend: with its blinding, which nobody knows but its owner and
   * whoever paid it. It is for the wallet that read it and goes nowhere else but to whoever proves the spend.
   */
  readonly input: ProofInputUtxo;
}

/** What reading a wallet's notes came to. */
export interface NotesRead {
  readonly notes: readonly PaidNote[];
  /** Outputs that were tried: every output of every transaction that was read. */
  readonly tried: number;
  /**
   * The pool's numbers of tokens the registry that was given does not hold, where an output this wallet could
   * open named one: such a note is left out, and the number says which registration to fetch.
   */
  readonly unknownNumbers: readonly bigint[];
}

/**
 * Reads a wallet's notes out of transactions of the pool: every output is
 * tried with the wallet's own viewing key, whatever tag it was published
 * with and whatever key its bytes name. `registry` is the pool's number for
 * each token a note may name, with the mint it stands for; SOL needs no
 * entry. `keys` is the wallet's key holder as the pool's SDK takes it: it is
 * asked to decrypt and to derive, and hands out no key.
 */
export async function readNotes(keys: ShieldedKeys, transactions: readonly IndexedShieldedTransaction[], registry: readonly (readonly [bigint, Address])[]): Promise<NotesRead> {
  const identity = keys.address();
  const own = keys.viewingPublicKeys()[0];
  if (!own) throw new RangeError('the wallet holds no viewing key');
  // The tag the pool's SDK looks a wallet's outputs up by.
  const tag = identity.signingPublicKey.confidentialViewTag();
  const made = new Map<string, { signature: string; slot: bigint }>();
  let tried = 0;
  const marked = transactions.map((transaction) => ({
    ...transaction,
    outputSlots: transaction.outputSlots.map((slot) => {
      tried += 1;
      made.set(hex(slot.outputContext.hash), { signature: transaction.txSignature, slot: transaction.slot });
      return { ...slot, viewTag: tag, payload: withViewingKey(slot.payload, own) };
    }),
  }));
  const wallet = new Wallet({ identity, registry: new AssetRegistry(registry) });
  const report = await decryptTransactions({ wallet, keys, transactions: marked });
  const notes = wallet.utxos().map((held): PaidNote => {
    const from = made.get(hex(held.outputContext.hash));
    if (!from) throw new Error('the pool\'s SDK handed back a note of no transaction it was given');
    return {
      asset: held.utxo.asset,
      amount: held.utxo.amount,
      ...(held.utxo.ringProgramId === undefined ? {} : { ring: held.utxo.ringProgramId }),
      signature: from.signature,
      slot: from.slot,
      leaf: held.outputContext.leafIndex,
      hash: hex(held.outputContext.hash),
      nullifier: hex(held.nullifier),
      spent: held.spent,
      input: new ProofInputUtxo({
        utxo: held.utxo,
        nullifierPublicKey: identity.nullifierPublicKey,
        nullifier: held.nullifier,
        ...(held.dataHash === undefined ? {} : { dataHash: held.dataHash }),
        ...(held.ringDataHash === undefined ? {} : { ringDataHash: held.ringDataHash }),
      }),
    };
  });
  notes.sort((a, b) => (a.leaf < b.leaf ? -1 : a.leaf > b.leaf ? 1 : 0));
  return { notes, tried, unknownNumbers: report.unknownAssetIds };
}

/** What `getTransaction` answers, as far as this file reads it. */
type RawInstruction = { readonly programIdIndex?: unknown; readonly accounts?: unknown; readonly data?: unknown; readonly stackHeight?: unknown };

/**
 * A transaction as a node's `getTransaction` answers it with `encoding:
 * "json"`, read into what this file takes. `decode58` turns the node's text
 * for an instruction's data into bytes. Throws a `RangeError` where the
 * answer is not a transaction of that shape: a node that leaves out how deep
 * an inner instruction ran cannot be read here, because nothing else says
 * which instruction called the pool's event.
 */
export function ledgerTransaction(answer: unknown, signature: string, decode58: (text: string) => Uint8Array): LedgerTransaction {
  const no = (what: string): never => {
    throw new RangeError(`the node's answer is not a transaction this file can read: ${what}`);
  };
  const record = (value: unknown, what: string): Record<string, unknown> => (typeof value === 'object' && value !== null && !Array.isArray(value) ? (value as Record<string, unknown>) : no(what));
  const list = (value: unknown, what: string): readonly unknown[] => (Array.isArray(value) ? value : no(what));
  const top = record(answer, 'it is no object');
  const meta = record(top['meta'], 'it has no meta');
  const message = record(record(top['transaction'], 'it has no transaction')['message'], 'it has no message');
  const slot = top['slot'];
  if (typeof slot !== 'number' || !Number.isSafeInteger(slot) || slot < 0) no('its slot is no number');
  const loaded = meta['loadedAddresses'] === undefined || meta['loadedAddresses'] === null ? {} : record(meta['loadedAddresses'], 'its loaded addresses');
  // The addresses an instruction names by their number: the message's own, then those it looked up, the writable ones first.
  const keys = [...list(message['accountKeys'], 'its account keys'), ...list(loaded['writable'] ?? [], 'its loaded addresses'), ...list(loaded['readonly'] ?? [], 'its loaded addresses')].map((key) =>
    typeof key === 'string' ? (key as Address) : no('an account key is no text'),
  );
  const instruction = (raw: unknown, height: number | undefined): LedgerInstruction => {
    const one = record(raw, 'an instruction') as RawInstruction;
    const stackHeight = height ?? one.stackHeight;
    if (typeof stackHeight !== 'number' || !Number.isInteger(stackHeight) || stackHeight < 1) no('it does not say how deep an inner instruction ran');
    const named = (index: unknown): Address => (typeof index === 'number' && Number.isInteger(index) && keys[index] !== undefined ? (keys[index] as Address) : no('an instruction names an account the transaction does not have'));
    if (typeof one.data !== 'string') no('the data of an instruction is no text');
    return { program: named(one.programIdIndex), accounts: list(one.accounts, 'the accounts of an instruction').map(named), data: decode58(one.data as string), stackHeight: stackHeight as number };
  };
  const inner = new Map<number, readonly unknown[]>();
  for (const entry of list(meta['innerInstructions'] ?? [], 'its inner instructions')) {
    const one = record(entry, 'an entry of its inner instructions');
    if (typeof one['index'] !== 'number') no('an entry of its inner instructions has no index');
    inner.set(one['index'] as number, list(one['instructions'], 'an entry of its inner instructions'));
  }
  const groups = list(message['instructions'], 'its instructions').map((raw, i) => ({ outer: instruction(raw, 1), inner: (inner.get(i) ?? []).map((within) => instruction(within, undefined)) }));
  return { signature, slot: BigInt(slot as number), failed: meta['err'] !== null && meta['err'] !== undefined, groups };
}
V62B_FILE_30
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-notes.test.ts" <<'V62B_FILE_31'
/**
 * What a wallet was paid, read from the ledger (`shared/src/ghost-engine/notes.ts`), on paper:
 *
 *   - the pool's transact as this repository reads it from its bytes, held against what the pool's own SDK writes;
 *   - the pool's event, and which transact of a transaction it belongs to;
 *   - which transactions went through the engine's refund door: what such a one paid is an order paid back;
 *   - a node's answer read as a transaction;
 *   - and, where `GHOST_ENGINE_RUN` names a run of the engine: every transact of the run's ring read from the bytes
 *     the run kept, and every wallet of the run reading its notes with the pool's SDK for JavaScript. What it finds
 *     is held against what the same wallets found with the pool's SDK for Rust when the run ended. And which of
 *     the run's transactions paid an order back, by the door each went through, held against what the run itself
 *     calls a refund;
 *   - what became of an order (`shared/src/ghost-engine/fate.ts`): the tag the service publishes a payment under,
 *     and the transaction that carries it. Against the run: for every order of the run, public or made of a note,
 *     the tags made here from what its maker knew are found in the one transaction that spent the order's note,
 *     a fill or a refund, and nowhere where nothing spent it.
 */
import { createHash } from 'node:crypto';
import { decodeSplAssetRegistry, encodeTransactInstructionData, InstructionTag } from '@heliuslabs/spr/interface';
import { ShieldedKeypair, SigningKey, X25519PublicKey, bytes16, bytes32, bytes33, initializePoseidon } from '@heliuslabs/spr/keypair';
import { AssetRegistry, type IndexedShieldedTransaction, LocalShieldedKeys, SOL_MINT, Wallet, decryptTransactions } from '@heliuslabs/spr/transaction';
import { type Address, getAddressDecoder, getBase58Decoder, getBase58Encoder } from '@solana/kit';
import { beforeAll, describe, expect, it } from 'vitest';
import { type Fate, type KeptTerms, RESULT_NOTES, fatesOf, resultTag } from '../shared/src/ghost-engine/fate.js';
import { type EngineLedger, FlowError, HISTORY_PAGE, paid, whatBecame } from '../shared/src/ghost-engine/flows.js';
import { type OrderTerms, marketAddress, publicOrderNote, termsBytes } from '../shared/src/ghost-engine/order.js';
import { OWN_NOTES_DOOR } from '../shared/src/ghost-engine/spend.js';
import {
  type LedgerInstruction, type LedgerTransaction, ledgerTransaction, paidBack, readNotes, readTransact, readTransactEvent, shieldedTransactions, withViewingKey,
} from '../shared/src/ghost-engine/notes.js';
import { NO_RUN, RUN, hex, landed, leaves, markets, ringTransacts, same, script, serviceSeed, startingAccounts, unhex, walletScan, walletSeeds } from './ghost-engine-run.js';

const decode = getAddressDecoder();
const POOL = 'ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW' as Address;
const GHOST = decode.decode(new Uint8Array(32).fill(84));
const OTHER = decode.decode(new Uint8Array(32).fill(9));
const TREE = decode.decode(new Uint8Array(32).fill(7));
const filled = (length: number, byte: number): Uint8Array => new Uint8Array(length).fill(byte);
const le = (n: bigint, bytes: number): number[] => Array.from({ length: bytes }, (_, i) => Number((n >> BigInt(8 * i)) & 0xffn));

/** A transact as the pool's SDK takes one to write, small and made up. */
const SHAPE = { inputs: 1, outputs: 2, publicAssetSlots: 1 } as const;
const COMMITMENT = { commitment: bytes32(filled(32, 0x61)), commitmentPok: bytes32(filled(32, 0x62)) };
/** A cache selection as the pool takes one: one slot read, one output written to a slot, and fourteen writes that are none. */
const CACHE = { readBitmap: 1n, writeSlots: [{ output: 1, slot: 3 }, ...Array.from({ length: 15 }, () => ({ output: 255, slot: 255 }))] };
const madeUp = (circuit: Parameters<typeof encodeTransactInstructionData>[0]['circuit'], more: Partial<Parameters<typeof encodeTransactInstructionData>[0]> = {}): Parameters<typeof encodeTransactInstructionData>[0] => ({
  expiryUnixTs: 1_900_000_000n,
  txViewingPk: bytes33(Uint8Array.of(4, ...filled(32, 0x21))),
  salt: bytes16(filled(16, 0x22)),
  interfaceTransfers: [],
  outputs: [
    { utxoHash: bytes32(filled(32, 0x31)), ownerTag: { kind: 'inline', value: bytes32(filled(32, 0x41)) }, data: Uint8Array.of(1, 2, 3, 4, 5) },
    { utxoHash: bytes32(filled(32, 0x32)), ownerTag: { kind: 'inline', value: bytes32(filled(32, 0x42)) } },
  ],
  messages: [],
  privateTxHash: bytes32(filled(32, 0x51)),
  circuit,
  proof: { a: filled(32, 0x71), b: filled(128, 0x72), c: filled(32, 0x73) } as never,
  inputs: [{ nullifierHash: bytes32(filled(32, 0x81)), treeIndex: 0 }],
  treeContexts: [{ utxoTreeRootIndex: 3, nullifierTreeRootIndex: 4 }],
  ...more,
});
/** The data of an instruction of the pool: the byte that names it, then what the pool's SDK writes for it. */
const written = (tag: number, value: Parameters<typeof encodeTransactInstructionData>[0]): Uint8Array => Uint8Array.of(tag, ...encodeTransactInstructionData(value));
/** The data of the pool's event for a transact: the byte of the instruction, the kind, the trees the inputs came from, the tree of the outputs and the place of the first. */
const eventData = (firstLeaf: bigint, tree: Uint8Array = filled(32, 7), inputTrees = 1): Uint8Array =>
  Uint8Array.of(InstructionTag.emitEvent, 2, ...le(BigInt(inputTrees), 4), ...Array.from({ length: inputTrees }, () => [...filled(32, 7), ...le(5n, 8)]).flat(), ...tree, ...le(firstLeaf, 8));

describe('a transact of the pool, read from its bytes', () => {
  it('reads what the pool\'s SDK writes: the key and the salt, every output with its tag and its bytes, the nullifiers', () => {
    const data = written(InstructionTag.ringTransact, madeUp({ kind: 'confidentialRingEddsa', ...SHAPE }));
    const read = readTransact(data, []);
    expect(read).not.toBeNull();
    expect(read?.kind).toBe(InstructionTag.ringTransact);
    expect(hex(read?.viewingKey ?? new Uint8Array())).toBe(`04${'21'.repeat(32)}`);
    expect(hex(read?.salt ?? new Uint8Array())).toBe('22'.repeat(16));
    expect(read?.outputs.map((o) => [hex(o.hash), hex(o.tag), o.data === null ? null : hex(o.data)])).toEqual([
      ['31'.repeat(32), '41'.repeat(32), '0102030405'],
      ['32'.repeat(32), '42'.repeat(32), null],
    ]);
    expect(read?.nullifiers.map(hex)).toEqual(['81'.repeat(32)]);
    expect(read?.messages).toEqual([]);
  });

  it('reads the three instructions that spend notes with a proof, and no other instruction of the pool', () => {
    const value = madeUp({ kind: 'confidentialSigner', ...SHAPE });
    for (const tag of [InstructionTag.transact, InstructionTag.ringTransact, InstructionTag.ringAuthorityTransact]) expect(readTransact(written(tag, value), [])?.kind).toBe(tag);
    for (const tag of [InstructionTag.deposit, InstructionTag.ringDeposit, InstructionTag.mergeTransact, InstructionTag.ringMergeTransact, InstructionTag.emitEvent, InstructionTag.createSplInterface, 24, 255]) {
      expect(readTransact(written(tag, value), []), `instruction ${tag}`).toBeNull();
    }
  });

  it('reads every kind of circuit the pool names, each by the length the pool\'s SDK writes for it', () => {
    const circuits: Parameters<typeof encodeTransactInstructionData>[0]['circuit'][] = [
      { kind: 'confidentialSigner', ...SHAPE },
      { kind: 'confidentialRingEddsa', ...SHAPE },
      { kind: 'ringAuthority', ...SHAPE },
      { kind: 'anonymousRingEddsa', ...SHAPE, proofData: { bsb22Commitment: COMMITMENT } },
      { kind: 'anonymousRingEddsa', ...SHAPE, proofData: { bsb22Commitment: COMMITMENT, defaultOwnerTag: bytes32(filled(32, 0x63)) } },
      { kind: 'confidentialSignerCached', ...SHAPE, cacheAccess: CACHE },
      { kind: 'confidentialRingEddsaCached', ...SHAPE, cacheAccess: CACHE },
      { kind: 'anonymousRingEddsaCached', ...SHAPE, proofData: { bsb22Commitment: COMMITMENT }, cacheAccess: CACHE },
      { kind: 'confidentialEddsa', ...SHAPE, proofData: { bsb22Commitment: COMMITMENT, ownerPk: bytes32(filled(32, 0x64)) } },
      { kind: 'confidentialEddsaCached', ...SHAPE, proofData: { bsb22Commitment: COMMITMENT, ownerPk: bytes32(filled(32, 0x64)) }, cacheAccess: CACHE },
    ];
    const lengths = new Set<number>();
    for (const circuit of circuits) {
      const data = written(InstructionTag.transact, madeUp(circuit));
      lengths.add(data.length);
      const read = readTransact(data, []);
      // What follows the circuit's name is read where it is: the nullifiers come after it and after the proof.
      expect(read?.nullifiers.map(hex), circuit.kind).toEqual(['81'.repeat(32)]);
      expect(read?.outputs.length, circuit.kind).toBe(2);
    }
    // Six lengths of a name: bare, with a hidden owner, with a key in the clear, and each of the three with a cache selection.
    expect(lengths.size).toBe(6);
  });

  it('reads what moves in the clear, hashes of data, messages, several inputs and trees', () => {
    const data = written(InstructionTag.ringTransact, madeUp({ kind: 'confidentialRingEddsa', inputs: 2, outputs: 2, publicAssetSlots: 2 }, {
      interfaceTransfers: [{ kind: 'solDeposit', amount: 5n }, { kind: 'solWithdrawal', amount: 6n }, { kind: 'splDeposit', amount: 7n, splInterfaceBump: 254 }, { kind: 'splWithdrawal', amount: 8n, splInterfaceBump: 253 }],
      dataHash: bytes32(filled(32, 0x91)),
      ringDataHash: bytes32(filled(32, 0x92)),
      messages: [{ viewTag: bytes32(filled(32, 0xa1)), data: Uint8Array.of(9, 8, 7) }, { viewTag: bytes32(filled(32, 0xa2)), data: new Uint8Array() }],
      inputs: [{ nullifierHash: bytes32(filled(32, 0x81)), treeIndex: 0 }, { nullifierHash: bytes32(filled(32, 0x82)), treeIndex: 1 }],
      treeContexts: [{ utxoTreeRootIndex: 3, nullifierTreeRootIndex: 4 }, { utxoTreeRootIndex: 5, nullifierTreeRootIndex: 6 }],
    }));
    const read = readTransact(data, []);
    expect(read?.nullifiers.map(hex)).toEqual(['81'.repeat(32), '82'.repeat(32)]);
    expect(read?.messages.map((m) => [hex(m.tag), hex(m.data)])).toEqual([['a1'.repeat(32), '090807'], ['a2'.repeat(32), '']]);
    expect(read?.outputs.length).toBe(2);
  });

  it('takes an output\'s tag from the accounts of the instruction where the output names one, and reads nothing where it names none there is', () => {
    const value = madeUp({ kind: 'confidentialSigner', ...SHAPE }, {
      outputs: [{ utxoHash: bytes32(filled(32, 0x31)), ownerTag: { kind: 'account', index: 1 }, data: Uint8Array.of(1) }],
    });
    const data = written(InstructionTag.transact, value);
    expect(hex(readTransact(data, [POOL, GHOST])?.outputs[0]?.tag ?? new Uint8Array())).toBe('54'.repeat(32));
    expect(readTransact(data, [POOL])).toBeNull();
  });

  it('reads nothing where the bytes are not a transact, whole: cut short anywhere, a byte more, a kind of circuit nobody named', () => {
    const data = written(InstructionTag.ringTransact, madeUp({ kind: 'confidentialRingEddsa', ...SHAPE }));
    expect(readTransact(data, [])).not.toBeNull();
    for (let length = 0; length < data.length; length++) expect(readTransact(data.subarray(0, length), []), `the first ${length} bytes`).toBeNull();
    expect(readTransact(Uint8Array.of(...data, 0), [])).toBeNull();
    // The kind of the circuit is two bytes after the hash of the private part: where the SDK wrote 1, write 9.
    const at = data.length - (1 + 4) - (1 + 33) - 192 - 3 - 2;
    expect([data[at], data[at + 1]]).toEqual([1, 0]);
    const unknown = Uint8Array.from(data);
    unknown[at] = 9;
    expect(readTransact(unknown, [])).toBeNull();
    // A flag that is neither 0 nor 1, where the first optional hash begins.
    const flag = 1 + 8 + 33 + 16 + 1;
    expect(data[flag]).toBe(0);
    const bent = Uint8Array.from(data);
    bent[flag] = 2;
    expect(readTransact(bent, [])).toBeNull();
  });
});

describe('the event the pool records beside a transact', () => {
  it('says which tree the outputs went to and where the first of them is', () => {
    expect(readTransactEvent(eventData(41n))).toEqual({ outputTree: TREE, firstLeaf: 41n });
    expect(readTransactEvent(eventData(2n ** 40n, filled(32, 7), 2))?.firstLeaf).toBe(2n ** 40n);
    expect(readTransactEvent(eventData(0n, filled(32, 7), 0))?.firstLeaf).toBe(0n);
  });

  it('is nothing else: another kind of event, another instruction, bytes cut short or a byte more, more trees than the pool spends from', () => {
    const data = eventData(41n);
    for (let length = 0; length < data.length; length++) expect(readTransactEvent(data.subarray(0, length))).toBeNull();
    expect(readTransactEvent(Uint8Array.of(...data, 0))).toBeNull();
    for (const kind of [0, 1, 3, 4]) expect(readTransactEvent(Uint8Array.of(InstructionTag.emitEvent, kind, ...data.subarray(2)))).toBeNull();
    expect(readTransactEvent(Uint8Array.of(InstructionTag.ringTransact, ...data.subarray(1)))).toBeNull();
    expect(readTransactEvent(eventData(41n, filled(32, 7), 3))).toBeNull();
  });
});

describe('the transacts of a transaction', () => {
  const transact = written(InstructionTag.ringTransact, madeUp({ kind: 'confidentialRingEddsa', ...SHAPE }));
  const at = (program: Address, data: Uint8Array, stackHeight: number, accounts: readonly Address[] = []): LedgerInstruction => ({ program, accounts, data, stackHeight });
  const transaction = (groups: LedgerTransaction['groups'], failed = false): LedgerTransaction => ({ signature: '5'.repeat(88), slot: 77n, failed, groups });
  /** A door of a ring's program: it calls the pool, and the pool records its event. */
  const door = (event: Uint8Array = eventData(41n)): LedgerTransaction['groups'][number] => ({ outer: at(GHOST, Uint8Array.of(24), 1), inner: [at(POOL, transact, 2), at(POOL, event, 3)] });

  it('finds the transact a ring\'s program called, with its event: every output with its place in the tree, and the ring', () => {
    const found = shieldedTransactions(transaction([door()]), POOL);
    expect(found.length).toBe(1);
    const one = found[0];
    expect([one?.slot, one?.txSignature, one?.proofless, one?.ringProgramId]).toEqual([77n, '5'.repeat(88), false, GHOST]);
    expect(one?.outputSlots.map((slot) => [hex(slot.outputContext.hash), slot.outputContext.tree, slot.outputContext.leafIndex, hex(slot.viewTag), hex(slot.payload)])).toEqual([
      ['31'.repeat(32), TREE, 41n, '41'.repeat(32), '0102030405'],
      ['32'.repeat(32), TREE, 42n, '42'.repeat(32), ''],
    ]);
    expect(one?.nullifiers.map((n) => hex(n))).toEqual(['81'.repeat(32)]);
    expect(hex(one?.txViewingPublicKey?.toBytes() ?? new Uint8Array())).toBe(`04${'21'.repeat(32)}`);
    expect(hex(one?.salt ?? new Uint8Array())).toBe('22'.repeat(16));
  });

  it('finds a transact a wallet sent to the pool itself, and names no ring for it', () => {
    const own = written(InstructionTag.transact, madeUp({ kind: 'confidentialSigner', ...SHAPE }));
    const found = shieldedTransactions(transaction([{ outer: at(POOL, own, 1), inner: [at(POOL, eventData(9n), 2)] }]), POOL);
    expect(found.map((one) => [one.outputSlots[0]?.outputContext.leafIndex, one.ringProgramId])).toEqual([[9n, undefined]]);
  });

  it('finds every transact of a transaction, each with its own event, in the order they ran', () => {
    const found = shieldedTransactions(transaction([door(eventData(41n)), { outer: at(OTHER, Uint8Array.of(1), 1), inner: [] }, door(eventData(43n))]), POOL);
    expect(found.map((one) => [one.eventIndex, one.outputSlots[0]?.outputContext.leafIndex])).toEqual([[0, 41n], [1, 43n]]);
  });

  it('passes over an event that something else called: anybody can call the pool\'s event instruction with bytes of their own', () => {
    // Called by another program, right after a transact that recorded no event of its own.
    expect(shieldedTransactions(transaction([{ outer: at(OTHER, Uint8Array.of(1), 1), inner: [at(POOL, transact, 2), at(POOL, eventData(41n), 2)] }]), POOL)).toEqual([]);
    // Called by another program that the transact's caller called before.
    expect(shieldedTransactions(transaction([{ outer: at(GHOST, Uint8Array.of(24), 1), inner: [at(POOL, transact, 2), at(OTHER, Uint8Array.of(1), 2), at(POOL, eventData(41n), 3)] }]), POOL)).toEqual([]);
    // An instruction of another program whose bytes look like a transact.
    expect(shieldedTransactions(transaction([{ outer: at(GHOST, Uint8Array.of(24), 1), inner: [at(OTHER, transact, 2), at(POOL, eventData(41n), 3)] }]), POOL)).toEqual([]);
    // The event of another instruction of the pool.
    expect(shieldedTransactions(transaction([{ outer: at(POOL, Uint8Array.of(InstructionTag.ringDeposit, 1, 2, 3), 1), inner: [at(POOL, eventData(41n), 2)] }]), POOL)).toEqual([]);
    // Bytes that look like the pool's event, in an instruction of another program that the transact called.
    expect(shieldedTransactions(transaction([{ outer: at(GHOST, Uint8Array.of(24), 1), inner: [at(POOL, transact, 2), at(OTHER, eventData(41n), 3)] }]), POOL)).toEqual([]);
  });

  it('takes the true event and leaves a forged one beside it', () => {
    const group = { outer: at(GHOST, Uint8Array.of(24), 1), inner: [at(POOL, eventData(999n), 2), at(POOL, transact, 2), at(POOL, eventData(41n), 3), at(OTHER, Uint8Array.of(1), 2), at(POOL, eventData(998n), 3)] };
    expect(shieldedTransactions(transaction([group]), POOL).map((one) => one.outputSlots[0]?.outputContext.leafIndex)).toEqual([41n]);
  });

  it('passes over a transact whose viewing key is no key: nothing in it can be opened', () => {
    const noKey = written(InstructionTag.ringTransact, madeUp({ kind: 'confidentialRingEddsa', ...SHAPE }, { txViewingPk: bytes33(Uint8Array.of(1, ...filled(32, 0x21))) }));
    expect(shieldedTransactions(transaction([{ outer: at(GHOST, Uint8Array.of(24), 1), inner: [at(POOL, noKey, 2), at(POOL, eventData(41n), 3)] }]), POOL)).toEqual([]);
  });

  it('finds nothing in a transact without its event, in a transaction that failed, and in one that never called the pool', () => {
    expect(shieldedTransactions(transaction([{ outer: at(GHOST, Uint8Array.of(24), 1), inner: [at(POOL, transact, 2)] }]), POOL)).toEqual([]);
    expect(shieldedTransactions(transaction([door()], true), POOL)).toEqual([]);
    expect(shieldedTransactions(transaction([{ outer: at(OTHER, Uint8Array.of(1), 1), inner: [] }]), POOL)).toEqual([]);
  });

  it('says which transactions paid an order back: those that went through the engine\'s refund door, with its payload or with a stage', () => {
    const through = (first: number, program: Address = GHOST): LedgerTransaction['groups'][number] => ({ outer: at(program, Uint8Array.of(first, 1, 2, 3), 1), inner: [at(POOL, transact, 2), at(POOL, eventData(41n), 3)] });
    expect([25, 9].map((first) => paidBack(transaction([through(first)]), GHOST))).toEqual([true, true]);
    // A market door is a fill, a payment of fees or an opening; a deposit is an order being made; none is an order paid back.
    expect([24, 8, 2, 3, 4, 0, 255].map((first) => paidBack(transaction([through(first)]), GHOST))).toEqual([false, false, false, false, false, false, false]);
    // Another program's instruction that begins with the same byte is no door of the engine, and the same holds where the engine is somebody else.
    expect(paidBack(transaction([through(25, OTHER)]), GHOST)).toBe(false);
    expect(paidBack(transaction([through(25)]), OTHER)).toBe(false);
    // The door has to be an instruction of the transaction itself: what the pool ran inside it begins with bytes of its own.
    expect(paidBack(transaction([{ outer: at(OTHER, Uint8Array.of(1), 1), inner: [at(GHOST, Uint8Array.of(25), 2)] }]), GHOST)).toBe(false);
    // One refund among other instructions is enough; a transaction that failed paid nothing back; neither did one that ran nothing.
    expect(paidBack(transaction([{ outer: at(OTHER, Uint8Array.of(1), 1), inner: [] }, through(25)]), GHOST)).toBe(true);
    expect(paidBack(transaction([through(25)], true), GHOST)).toBe(false);
    expect(paidBack(transaction([]), GHOST)).toBe(false);
    expect(paidBack(transaction([{ outer: at(GHOST, new Uint8Array(), 1), inner: [] }]), GHOST)).toBe(false);
  });
});

describe('an output with a wallet\'s viewing key written where the ring left the recipient out', () => {
  const key = X25519PublicKey.fromBytes(Uint8Array.of(4, ...filled(32, 0x0c)));
  /** An encrypted output as the pool's encoding frames it: 1, the length of the rest, the scheme, a viewing key, the ciphertext. */
  const framed = (scheme: number, rest = filled(40, 0xee)): Uint8Array => Uint8Array.of(1, ...le(BigInt(1 + 33 + rest.length), 4), scheme, 4, ...filled(32, 0x5d), ...rest);

  it('changes those 33 bytes and no other, for an output of the pool\'s own ring and of another ring', () => {
    for (const scheme of [3, 4]) {
      const was = framed(scheme);
      const now = withViewingKey(was, key);
      expect(hex(now.subarray(6, 39))).toBe(hex(key.toBytes()));
      expect([hex(now.subarray(0, 6)), hex(now.subarray(39))]).toEqual([hex(was.subarray(0, 6)), hex(was.subarray(39))]);
      expect(hex(was.subarray(6, 39))).toBe(`04${'5d'.repeat(32)}`);
    }
  });

  it('hands back as they are bytes that are no such output: empty, another scheme, not encrypted, a length that is not theirs', () => {
    for (const other of [new Uint8Array(), framed(5), framed(0), Uint8Array.of(0, ...framed(4).subarray(1)), framed(4).subarray(0, 60), Uint8Array.of(...framed(4), 0)]) {
      expect(hex(withViewingKey(other, key))).toBe(hex(other));
    }
  });
});

describe('a node\'s answer, read as a transaction', () => {
  const text58 = getBase58Decoder();
  const bytes58 = getBase58Encoder();
  const decode58 = (text: string): Uint8Array => new Uint8Array(bytes58.encode(text));
  const answer = (): Record<string, unknown> => ({
    slot: 77,
    meta: {
      err: null,
      loadedAddresses: { writable: [TREE], readonly: [OTHER] },
      innerInstructions: [{ index: 1, instructions: [{ programIdIndex: 1, accounts: [0, 3], data: text58.decode(Uint8Array.of(19, 1, 2)), stackHeight: 2 }, { programIdIndex: 1, accounts: [], data: text58.decode(Uint8Array.of(14, 2)), stackHeight: 3 }] }],
    },
    transaction: { message: { accountKeys: [GHOST, POOL], instructions: [{ programIdIndex: 2, accounts: [], data: '', stackHeight: null }, { programIdIndex: 0, accounts: [1, 2, 3], data: text58.decode(Uint8Array.of(24, 9)), stackHeight: null }] } },
  });

  it('names every instruction\'s program and accounts, the looked-up ones after the message\'s own, and how deep each ran', () => {
    const read = ledgerTransaction(answer(), 'sig', decode58);
    expect([read.signature, read.slot, read.failed, read.groups.length]).toEqual(['sig', 77n, false, 2]);
    expect(read.groups[0]).toEqual({ outer: { program: TREE, accounts: [], data: new Uint8Array(), stackHeight: 1 }, inner: [] });
    expect(read.groups[1]?.outer).toEqual({ program: GHOST, accounts: [POOL, TREE, OTHER], data: Uint8Array.of(24, 9), stackHeight: 1 });
    expect(read.groups[1]?.inner).toEqual([
      { program: POOL, accounts: [GHOST, OTHER], data: Uint8Array.of(19, 1, 2), stackHeight: 2 },
      { program: POOL, accounts: [], data: Uint8Array.of(14, 2), stackHeight: 3 },
    ]);
  });

  it('says that a transaction failed', () => {
    const failed = answer();
    (failed['meta'] as Record<string, unknown>)['err'] = { InstructionError: [1, { Custom: 7434 }] };
    expect(ledgerTransaction(failed, 'sig', decode58).failed).toBe(true);
  });

  it('refuses an answer it cannot read, and one that does not say how deep an inner instruction ran', () => {
    const bend = (change: (a: Record<string, unknown>) => void): Record<string, unknown> => {
      const a = answer();
      change(a);
      return a;
    };
    const inner = (a: Record<string, unknown>): Record<string, unknown> => (((a['meta'] as Record<string, unknown>)['innerInstructions'] as Record<string, unknown>[])[0]?.['instructions'] as Record<string, unknown>[])[0] ?? {};
    for (const bad of [
      null, 'text', [],
      bend((a) => delete a['meta']),
      bend((a) => delete a['transaction']),
      bend((a) => (a['slot'] = '77')),
      bend((a) => delete inner(a)['stackHeight']),
      bend((a) => (inner(a)['stackHeight'] = 0)),
      bend((a) => (inner(a)['programIdIndex'] = 9)),
      bend((a) => (inner(a)['accounts'] = [0, 9])),
      bend((a) => (inner(a)['data'] = 5)),
    ]) expect(() => ledgerTransaction(bad, 'sig', decode58)).toThrow(RangeError);
  });
});

describe('what became of an order: the tags the service publishes what it pays under', () => {
  const addressOf = (seed: number) => ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(filled(32, seed) as never)).shieldedAddress();
  const terms = (): OrderTerms => ({ side: 'buy', limit: 36_743_208n, lastSlot: 149n, nonce: 1_932_287_472_935_555_589n, pay: addressOf(31) });
  const order = (): KeptTerms => ({ terms: terms(), note: filled(32, 0x55) });
  const other = filled(32, 0x44);
  const at = (program: Address, data: Uint8Array, stackHeight: number): LedgerInstruction => ({ program, accounts: [], data, stackHeight });
  /**
   * A transaction of a ring's program through one of its doors: it calls the pool with a transact whose two outputs
   * are published under these tags, and the pool records its event. The outputs are leaves 41 and 42.
   */
  const through = (door: number, tags: readonly [Uint8Array, Uint8Array], more: { signature?: string; slot?: bigint; failed?: boolean; program?: Address; recorder?: Address } = {}): LedgerTransaction => {
    const transact = written(InstructionTag.ringTransact, madeUp({ kind: 'confidentialRingEddsa', ...SHAPE }, {
      outputs: [
        { utxoHash: bytes32(filled(32, 0x31)), ownerTag: { kind: 'inline', value: bytes32(tags[0]) }, data: Uint8Array.of(1, 2, 3, 4, 5) },
        { utxoHash: bytes32(filled(32, 0x32)), ownerTag: { kind: 'inline', value: bytes32(tags[1]) } },
      ],
    }));
    return {
      signature: more.signature ?? 'a'.repeat(88),
      slot: more.slot ?? 77n,
      failed: more.failed ?? false,
      groups: [{ outer: at(more.program ?? GHOST, Uint8Array.of(door, 1, 2, 3), 1), inner: [at(POOL, transact, 2), at(more.recorder ?? POOL, eventData(41n), 3)] }],
    };
  };
  const one = async (transactions: readonly LedgerTransaction[], now = 100n): Promise<Fate | undefined> => (await fatesOf([order()], transactions, GHOST, POOL, now))[0];

  beforeAll(async () => {
    await initializePoseidon();
  });

  it('is 31 bytes of SHA-256 over the service\'s words, the terms, the address and the note, after a zero byte; anything else of the order makes another', async () => {
    const tag = await resultTag(order(), 0);
    // The same made another way: the 177 bytes the service hashes, as its source writes them.
    const all = Buffer.concat([Buffer.from('GHOST V50A'), Buffer.from('result tag'), termsBytes(terms()), terms().pay.toBytes(), filled(32, 0x55), Uint8Array.of(0)]);
    expect(all.length).toBe(10 + 10 + 25 + 99 + 32 + 1);
    const want = createHash('sha256').update(all).digest();
    want[0] = 0;
    expect([tag.length, hex(tag)]).toEqual([32, want.toString('hex')]);
    expect(RESULT_NOTES).toBe(2);
    const others: KeptTerms[] = [
      { terms: terms(), note: filled(32, 0x56) },
      { terms: { ...terms(), side: 'sell' }, note: filled(32, 0x55) },
      { terms: { ...terms(), limit: 36_743_209n }, note: filled(32, 0x55) },
      { terms: { ...terms(), lastSlot: 150n }, note: filled(32, 0x55) },
      { terms: { ...terms(), nonce: 1n }, note: filled(32, 0x55) },
      { terms: { ...terms(), pay: addressOf(32) }, note: filled(32, 0x55) },
    ];
    const seen = new Set([hex(tag), hex(await resultTag(order(), 1))]);
    for (const another of others) for (let j = 0; j < RESULT_NOTES; j++) seen.add(hex(await resultTag(another, j)));
    expect(seen.size).toBe(2 + 2 * others.length);
    // A note is named by 32 bytes, and an order is paid a first note and at most a second.
    await expect(resultTag({ terms: terms(), note: filled(31, 0x55) }, 0)).rejects.toThrow(RangeError);
    for (const j of [-1, 2, 0.5]) await expect(resultTag(order(), j)).rejects.toThrow(RangeError);
  });

  it('finds the transaction that paid an order among those that went through the engine\'s market door or its refund door, and says which it was', async () => {
    const [first, second] = [await resultTag(order(), 0), await resultTag(order(), 1)];
    // A fill: one note, wherever among the outputs it stands; or two, where a purchase got change.
    for (const door of [24, 8]) {
      expect(await one([through(door, [other, first])]), String(door)).toEqual({ state: 'filled', signature: 'a'.repeat(88), slot: 77n, leaves: [42n] });
      expect(await one([through(door, [first, second])]), String(door)).toEqual({ state: 'filled', signature: 'a'.repeat(88), slot: 77n, leaves: [41n, 42n] });
    }
    // A refund, with its payload or with a stage.
    for (const door of [25, 9]) expect(await one([through(door, [first, other])]), String(door)).toEqual({ state: 'paid_back', signature: 'a'.repeat(88), slot: 77n, leaves: [41n] });
    // Several orders are told in the order they were named, each by itself.
    const sold: KeptTerms = { terms: { ...terms(), side: 'sell', nonce: 7n }, note: filled(32, 0x57) };
    const none: KeptTerms = { terms: { ...terms(), nonce: 8n }, note: filled(32, 0x58) };
    const read = [through(24, [other, first], { signature: 'a'.repeat(88), slot: 77n }), through(25, [await resultTag(sold, 0), other], { signature: 'b'.repeat(88), slot: 90n })];
    expect((await fatesOf([sold, none, order()], read, GHOST, POOL, 100n)).map((fate) => [fate.state, 'signature' in fate ? fate.signature[0] : '-'])).toEqual([['paid_back', 'b'], ['waiting', '-'], ['filled', 'a']]);
  });

  it('takes nothing else for a payment: another door, another ring, a transaction that failed, an event the pool did not record, and no copy of a tag in a later transaction', async () => {
    const [first, second] = [await resultTag(order(), 0), await resultTag(order(), 1)];
    const not = { state: 'waiting' };
    // The door for a wallet's own notes, the door for deposits, and no door at all: anybody gets a tag published there.
    for (const door of [3, 2, 4, 0, 255]) expect(await one([through(door, [first, second])]), String(door)).toEqual(not);
    // The door of another program, and the engine's door around a transact that is not of its ring's making.
    expect(await one([through(24, [first, second], { program: OTHER })])).toEqual(not);
    expect(await fatesOf([order()], [through(24, [first, second])], OTHER, POOL, 100n)).toEqual([not]);
    expect(await one([through(24, [first, second], { failed: true })])).toEqual(not);
    expect(await one([through(24, [first, second], { recorder: OTHER })])).toEqual(not);
    // Once a tag is public anybody can publish it again. The oldest transaction that carries it paid the order.
    const paid = through(24, [other, first], { signature: 'a'.repeat(88), slot: 77n });
    const copy = through(25, [first, other], { signature: 'b'.repeat(88), slot: 90n });
    expect(await one([paid, copy])).toEqual({ state: 'filled', signature: 'a'.repeat(88), slot: 77n, leaves: [42n] });
    // And a second tag of the order in another transaction is no part of the payment.
    const elsewhere = through(24, [second, other], { signature: 'c'.repeat(88), slot: 91n });
    expect(await one([paid, elsewhere])).toEqual({ state: 'filled', signature: 'a'.repeat(88), slot: 77n, leaves: [42n] });
    // A transaction that goes through the engine's door and, in another instruction, has another ring's program
    // publish the tag: the door pays what its own transact carries, and that one carries no tag of the order.
    const beside = through(24, [other, other]);
    const foreign = through(24, [first, second], { program: OTHER });
    expect(await one([{ ...beside, groups: [...beside.groups, ...foreign.groups] }])).toEqual(not);
    // Another program whose own first byte reads like the market door, and which calls the engine's door for a
    // wallet's own notes: the engine called the pool, so the transact is of the engine's ring, but no door of the
    // engine that pays was gone through.
    const inside = through(3, [first, second]).groups[0];
    if (!inside) throw new Error('no instruction');
    const wrapped: LedgerTransaction = {
      signature: 'd'.repeat(88),
      slot: 78n,
      failed: false,
      groups: [{ outer: at(OTHER, Uint8Array.of(24, 1, 2, 3), 1), inner: [{ ...inside.outer, stackHeight: 2 }, ...inside.inner.map((instruction) => ({ ...instruction, stackHeight: instruction.stackHeight + 1 }))] }],
    };
    expect(shieldedTransactions(wrapped, POOL).map((transact) => transact.ringProgramId)).toEqual([GHOST]);
    expect(await one([wrapped])).toEqual(not);
  });

  it('is read from a market\'s history the oldest transaction first, whatever the ledger lists that failed, and against the slot the ledger is at', async () => {
    const first = await resultTag(order(), 0);
    const paid = through(24, [other, first], { signature: 'a'.repeat(88), slot: 77n });
    const copy = through(25, [first, other], { signature: 'b'.repeat(88), slot: 90n });
    // The newest first, as a node lists them: the copy, a transaction that failed and that the ledger does not
    // hand out, and the payment.
    const listed = [{ signature: copy.signature, slot: 90n, failed: false }, { signature: 'f'.repeat(88), slot: 80n, failed: true }, { signature: paid.signature, slot: 77n, failed: false }];
    const asked: string[] = [];
    const ledger = {
      slot: async () => 200n,
      history: async () => listed,
      async transaction(signature: string) {
        asked.push(signature[0] ?? '');
        return [paid, copy].find((one) => one.signature === signature) ?? null;
      },
    } as unknown as EngineLedger;
    const service = addressOf(9);
    const config = { program: GHOST, service, platform: service };
    const mint = decode.decode(filled(32, 71));
    const never: KeptTerms = { terms: { ...terms(), nonce: 5n }, note: filled(32, 0x59) };
    const later: KeptTerms = { terms: { ...terms(), nonce: 6n, lastSlot: 200n }, note: filled(32, 0x5a) };
    const became = await whatBecame(ledger, config, mint, [order(), never, later]);
    // The payment is the older of the two that carry the tag. An order nothing paid has lapsed where the ledger is
    // past its last slot, and waits where it is not.
    expect(became.fates).toEqual([{ state: 'filled', signature: 'a'.repeat(88), slot: 77n, leaves: [42n] }, { state: 'lapsed' }, { state: 'waiting' }]);
    expect([became.transactions, became.more, asked]).toEqual([2, false, ['a', 'b']]);
  });

  it('says of an order nothing paid whether it can still be filled: waiting until its last slot, lapsed after', async () => {
    expect([await one([], 148n), await one([], 149n), await one([], 150n)]).toEqual([{ state: 'waiting' }, { state: 'waiting' }, { state: 'lapsed' }]);
    // What paid it, paid it, whenever it is asked.
    const first = await resultTag(order(), 0);
    expect((await one([through(25, [first, other])], 1_000n))?.state).toBe('paid_back');
  });
});

describe.skipIf(!RUN)('the notes of a run of the engine, read with the pool\'s SDK for JavaScript', () => {
  const sign58 = getBase58Decoder();
  /** Every transaction of the run's ring, as a ledger would hand it out: the ring's program calls the pool, the pool records its event. */
  let ring: LedgerTransaction[] = [];
  let read: IndexedShieldedTransaction[] = [];
  let registry: (readonly [bigint, Address])[] = [];
  /** The run's ten wallets: its nine test wallets, and the wallet of its service. */
  const wallets = (): string[] => [...Object.keys(walletSeeds()), 'service'];
  const keysOf = (who: string): LocalShieldedKeys => LocalShieldedKeys.fromKeypair(ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes((who === 'service' ? serviceSeed() : walletSeeds()[who] ?? new Uint8Array(32)) as never)));
  const mintOf = (label: string): Address => (label === 'sol' ? SOL_MINT : decode.decode(markets()[label]?.mint ?? new Uint8Array(32)));

  beforeAll(async () => {
    await initializePoseidon();
    const made = leaves();
    ring = ringTransacts().map(({ name, data, first: door }) => {
      const first = made.filter((leaf) => leaf.transaction === name).map((leaf) => leaf.leaf).sort((a, b) => (a < b ? -1 : 1))[0];
      if (first === undefined) throw new Error(`the run wrote down no leaf of ${name}`);
      const { slot, signature } = landed(name);
      return {
        signature: sign58.decode(signature),
        slot,
        failed: false,
        // The engine's instruction begins with the byte the run sent it with: it names the door the transact came through.
        groups: [{ outer: { program: GHOST, accounts: [], data: Uint8Array.of(door), stackHeight: 1 }, inner: [{ program: POOL, accounts: [], data: Uint8Array.of(InstructionTag.ringTransact, ...data), stackHeight: 2 }, { program: POOL, accounts: [], data: eventData(first), stackHeight: 3 }] }],
      };
    });
    read = ring.flatMap((transaction) => shieldedTransactions(transaction, POOL));
    // The pool's number for each token of the run, as the run's ledger starts with it.
    const pool = new Uint8Array(getBase58Encoder().encode(POOL));
    registry = startingAccounts().filter((account) => same(account.owner, pool) && account.data.length === 48 && account.data[0] === 5).map((account) => {
      const record = decodeSplAssetRegistry(account.data);
      return [record.assetId, record.mint] as const;
    });
  });

  it('reads every transact of the run\'s ring from its bytes: 32, and their outputs are the leaves the run wrote down, each in its place', () => {
    expect(ring.length).toBe(32);
    expect(read.length).toBe(32);
    const made = leaves();
    let outputs = 0;
    ringTransacts().forEach(({ name }, i) => {
      const want = made.filter((leaf) => leaf.transaction === name).map((leaf) => [leaf.leaf, leaf.hash]);
      expect(read[i]?.outputSlots.map((slot) => [slot.outputContext.leafIndex, hex(slot.outputContext.hash)]), name).toEqual(want);
      expect(read[i]?.ringProgramId, name).toBe(GHOST);
      outputs += want.length;
    });
    // Every leaf of the tree that no deposit made is an output read here.
    expect(outputs).toBe(made.filter((leaf) => ringTransacts().some((t) => t.name === leaf.transaction)).length);
    expect(registry.map(([number]) => number).sort()).toEqual([2n, 3n, 4n]);
  });

  it('finds for every wallet of the run what it found with the pool\'s SDK for Rust: the same notes, of the same tokens, in the same places, the same of them unspent', async () => {
    const found = walletScan();
    expect(found.length).toBe(27);
    expect(wallets().length).toBe(10);
    let notes = 0;
    for (const who of wallets()) {
      const want = found.filter((note) => note.wallet === who).map((note) => [note.leaf, mintOf(note.asset), note.amount, note.hash, !note.unspent]).sort((a, b) => ((a[0] as bigint) < (b[0] as bigint) ? -1 : 1));
      const got = await readNotes(keysOf(who), read, registry);
      expect(got.notes.map((note) => [note.leaf, note.asset, note.amount, note.hash, note.spent]), who).toEqual(want);
      expect(got.unknownNumbers, who).toEqual([]);
      expect(got.notes.every((note) => note.ring === GHOST), who).toBe(true);
      // The number a note names is the pool's: the registry of the ledger resolves it to the token the run paid.
      for (const note of found.filter((n) => n.wallet === who && n.asset !== 'sol')) expect(registry.find(([number]) => number === note.number)?.[1], who).toBe(mintOf(note.asset));
      notes += got.notes.length;
    }
    expect(notes).toBe(27);
    console.log(`notes: ${read.length} transacts of the run's ring read from the bytes the run kept, ${read.reduce((sum, one) => sum + one.outputSlots.length, 0)} outputs, each the leaf the run wrote down; the ${wallets().length} wallets of the run found with the pool's SDK for JavaScript the ${notes} notes they found with its SDK for Rust, ${found.filter((note) => note.unspent).length} of them unspent`);
  });

  it('says of the run\'s own transactions which paid an order back: the ones the run calls refunds, whoever sent them, with their payload or with a stage; and what a market paid a wallet says so of the notes they made', async () => {
    const names = ringTransacts().map(({ name }) => name);
    const refunds = leaves().filter((leaf) => leaf.what === 'refund');
    // What the run calls a refund is a leaf a refund door made, and every refund door made one: five of them. Four
    // carried their payload and one found it in a stage; the service's wallet paid for two, their makers' relayer
    // for three.
    const back = ring.map((transaction, i) => ({ name: names[i] ?? '', door: transaction.groups[0]?.outer.data[0] ?? -1, is: paidBack(transaction, GHOST) })).filter((one) => one.is);
    expect(back.map((one) => one.name)).toEqual(refunds.map((leaf) => leaf.transaction));
    expect(back.map((one) => one.door).sort((a, b) => a - b)).toEqual([9, 25, 25, 25, 25]);
    expect(back.map((one) => landed(one.name).payer).sort()).toEqual(['relayer', 'relayer', 'relayer', 'service', 'service']);
    expect(ring.filter((transaction) => [9, 25].includes(transaction.groups[0]?.outer.data[0] ?? -1)).length).toBe(5);
    // The same through the reading a page runs: a ledger that holds the transactions of the run's ring and hands
    // their history out a page at a time, newest first, whatever account is asked for.
    const history = [...ring].reverse().map(({ signature, slot }) => ({ signature, slot, failed: false }));
    const accounts = new Map(startingAccounts().map((account) => [decode.decode(account.address) as string, account.data]));
    const asked: string[] = [];
    const ledger = {
      account: async (address: Address) => accounts.get(address) ?? null,
      async history(_: Address, limit: number, before?: string) {
        asked.push(before ?? '-');
        const from = before === undefined ? 0 : history.findIndex((entry) => entry.signature === before) + 1;
        return history.slice(from, from + limit);
      },
      transaction: async (signature: string) => ring.find((one) => one.signature === signature) ?? null,
    } as unknown as EngineLedger;
    const service = ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(serviceSeed() as never)).shieldedAddress();
    const config = { program: GHOST, service, platform: service };
    let said = 0;
    const whose = new Set<string>();
    for (const who of wallets()) {
      const got = await paid({ keys: keysOf(who) }, ledger, config, mintOf('t300'));
      expect([got.transactions, got.more], who).toEqual([ring.length, false]);
      const hers = got.notes.filter((note) => note.paidBack);
      // An order paid back is a note of lamports, all the order held, to the address the order names.
      expect(hers.map((note) => [note.leaf, note.asset, note.amount, note.hash]), who).toEqual(refunds.filter((leaf) => leaf.owner === who).map((leaf) => [leaf.leaf, SOL_MINT, leaf.amount, leaf.hash]));
      // And every other note the wallet found here is a payment: what an order bought, change, a creator's fees.
      const found = walletScan().filter((note) => note.wallet === who && (note.asset === 'sol' || note.asset === 't300'));
      expect(got.notes.length, who).toBe(found.length);
      said += hers.length;
      if (hers.length > 0) whose.add(who);
    }
    expect([said, [...whose].sort()]).toEqual([5, ['alice', 'bob', 'carol', 'stranger']]);
    expect(asked.length).toBe(wallets().length * Math.ceil((ring.length + 1) / HISTORY_PAGE));
    console.log(`refunds: ${back.length} transactions of the run went through the refund door, ${back.filter((one) => one.door === 25).length} with their payload and ${back.filter((one) => one.door === 9).length} with a stage, ${back.filter((one) => landed(one.name).payer === 'service').length} of them paid for by the service's wallet; each made the leaf the run calls a refund, and what a market paid a wallet said of those ${said} notes, of ${whose.size} wallets, and of no other, that they are orders paid back`);
  });

  it('says of every order of the run what became of it, by its tags alone: the transaction that spent the order\'s note, a fill or a refund, or none; and makes the note of every public order again from what its maker kept', async () => {
    const made = leaves();
    const names = ringTransacts().map(({ name }) => name);
    const lines = script().filter((line) => line.kind === 'public' || line.kind === 'hidden');
    const service = ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(serviceSeed() as never)).shieldedAddress();
    const last = script().reduce((max, line) => (line.slot > max ? line.slot : max), 0n);
    const count = { orders: 0, public: 0, filled: 0, back: 0, neither: 0, notes: 0, waited: 0, lapsed: 0 };
    const ofMarket: { name: string; order: KeptTerms; fate: Fate }[] = [];
    for (const line of lines) {
      const name = line.name;
      const who = line.detail['maker'] ?? '';
      const pay = ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes((walletSeeds()[who] ?? new Uint8Array(32)) as never)).shieldedAddress();
      const terms: OrderTerms = { side: line.detail['side'] === '1' ? 'buy' : 'sell', limit: BigInt(line.detail['limit'] ?? '0'), lastSlot: BigInt(line.detail['expiry'] ?? '0'), nonce: BigInt(line.detail['nonce'] ?? '0'), pay };
      const note = made.find((leaf) => leaf.transaction === name && leaf.what === 'order');
      if (!note) throw new Error(`${name}: the run wrote down no note of this order`);
      const order: KeptTerms = { terms, note: unhex(note.hash) };
      // A public order: its note is made again from what its maker kept of it, the lamports, the terms, the blinding.
      if (line.kind === 'public') {
        const market = await marketAddress(GHOST, mintOf(line.detail['market'] ?? ''), service.viewingPublicKey.toBytes());
        expect(hex(publicOrderNote(GHOST, { market, terms, lamports: BigInt(line.detail['amount'] ?? '0'), blinding: unhex(note.blinding) })), name).toBe(note.hash);
        count.public += 1;
      }
      // What the run's own bytes say paid it: the one transact of the ring that spent the order's note.
      const spentBy = ring.map((transaction, i) => ({ transaction, name: names[i] ?? '' })).filter(({ transaction }) => shieldedTransactions(transaction, POOL).some((transact) => transact.nullifiers.some((nullifier) => hex(nullifier) === note.nullifier)));
      expect(spentBy.length, name).toBeLessThanOrEqual(1);
      const [fate] = await fatesOf([order], ring, GHOST, POOL, last);
      if (!fate) throw new Error(`${name}: no fate`);
      const by = spentBy[0];
      if (by === undefined) {
        // Nothing spent it: none of its tags stands anywhere in the run.
        expect(fate, name).toEqual({ state: terms.lastSlot < last ? 'lapsed' : 'waiting' });
        count.neither += 1;
      } else {
        // The notes that transaction made for the order's maker are the ones its tags stand on, in their places.
        const hers = made.filter((leaf) => leaf.transaction === by.name && leaf.owner === who);
        expect(hers.length, name).toBeGreaterThan(0);
        const back = hers.every((leaf) => leaf.what === 'refund');
        expect(fate, name).toEqual({ state: back ? 'paid_back' : 'filled', signature: by.transaction.signature, slot: by.transaction.slot, leaves: hers.map((leaf) => leaf.leaf) });
        expect(paidBack(by.transaction, GHOST), name).toBe(back);
        if (back) count.back += 1;
        else count.filled += 1;
        count.notes += hers.length;
        // Read as far as the transaction before that one, and asked in the slot that one landed in, the order is
        // not paid yet. A fill lands by the order's last slot: the order was waiting. A refund lands after it,
        // for the engine's program pays no order back that can still be filled: the order had lapsed.
        expect(by.transaction.slot > terms.lastSlot, name).toBe(back);
        const earlier = await fatesOf([order], ring.slice(0, ring.indexOf(by.transaction)), GHOST, POOL, by.transaction.slot);
        expect(earlier, name).toEqual([{ state: back ? 'lapsed' : 'waiting' }]);
        if (back) count.lapsed += 1;
        else count.waited += 1;
      }
      count.orders += 1;
      if (line.detail['market'] === 't300') ofMarket.push({ name, order, fate });
    }
    // The run made eighteen orders, and every one was paid in the end: thirteen were filled, one of them by a
    // stranger who sent the service's own delivery on; five were paid back, three by their makers. Before it was
    // filled each of the thirteen was waiting, and each of the five had lapsed before it was paid back: the
    // engine's program pays no order back that can still be filled.
    expect([count.orders, count.public, count.filled, count.back, count.neither, count.waited, count.lapsed]).toEqual([18, 10, 13, 5, 0, 13, 5]);
    // The same through the reading a page runs: a ledger that hands the history out a page at a time, newest first.
    const history = [...ring].reverse().map(({ signature, slot }) => ({ signature, slot, failed: false }));
    const asked: string[] = [];
    const ledgerOf = (lacking?: string): EngineLedger => ({
      slot: async () => last,
      async history(_: Address, limit: number, before?: string) {
        asked.push(before ?? '-');
        const from = before === undefined ? 0 : history.findIndex((entry) => entry.signature === before) + 1;
        return history.slice(from, from + limit);
      },
      transaction: async (signature: string) => (signature === lacking ? null : ring.find((one) => one.signature === signature) ?? null),
    }) as unknown as EngineLedger;
    const config = { program: GHOST, service, platform: service };
    const orders = ofMarket.map((one) => one.order);
    const all = await whatBecame(ledgerOf(), config, mintOf('t300'), orders);
    expect([all.fates, all.transactions, all.more]).toEqual([ofMarket.map((one) => one.fate), ring.length, false]);
    expect(asked.length).toBe(Math.ceil((ring.length + 1) / HISTORY_PAGE));
    // Read one page back only, it says that it stopped, and an order that was paid before that reads as not paid.
    const newest = await whatBecame(ledgerOf(), config, mintOf('t300'), orders, { pages: 1 });
    expect([newest.transactions, newest.more]).toEqual([HISTORY_PAGE, true]);
    const found = (fates: readonly Fate[]): number => fates.filter((fate) => fate.state === 'filled' || fate.state === 'paid_back').length;
    expect(found(newest.fates)).toBeLessThan(found(all.fates));
    newest.fates.forEach((fate, i) => {
      if (fate.state === 'filled' || fate.state === 'paid_back') expect(fate, ofMarket[i]?.name).toEqual(ofMarket[i]?.fate);
    });
    // Read back to a slot, nothing older is asked for: an order that landed in that slot was paid in it or after.
    const paidLate = ofMarket.filter((one) => 'slot' in one.fate).sort((a, b) => ('slot' in a.fate && 'slot' in b.fate ? Number(b.fate.slot - a.fate.slot) : 0))[0];
    if (!paidLate || !('slot' in paidLate.fate)) throw new Error('no order of the first market was paid');
    const askedBefore = asked.length;
    const since = await whatBecame(ledgerOf(), config, mintOf('t300'), [paidLate.order], { sinceSlot: paidLate.fate.slot });
    expect([since.fates, since.transactions < ring.length]).toEqual([[paidLate.fate], true]);
    // The slot is within the newest page: no page after it is asked for.
    expect(asked.length - askedBefore).toBe(1);
    // What cannot be read is said: a number of pages that is none, and a transaction the ledger lists and does not hand out.
    for (const pages of [0, 101, 1.5]) await expect(whatBecame(ledgerOf(), config, mintOf('t300'), orders, { pages })).rejects.toMatchObject({ code: 'BAD_FORM', step: 'fates' });
    const lost = whatBecame(ledgerOf(ring[3]?.signature), config, mintOf('t300'), orders);
    await expect(lost).rejects.toBeInstanceOf(FlowError);
    await expect(lost).rejects.toMatchObject({ code: 'NOT_READ', step: 'fates' });
    console.log(`fates: ${count.orders} orders of the run (${count.public} public, ${count.orders - count.public} made of notes) told what became of them by the tags the service publishes its payments under, made here from what each maker knew: ${count.filled} filled and ${count.back} paid back, each in the one transaction that spent the order's note, on the ${count.notes} notes those transactions made for the makers; read only as far as the transaction before, ${count.waited} were still waiting and ${count.lapsed} had lapsed; the note of each public order made again from what its maker kept`);
  });

  it('reads the same where a market\'s history leaves out the orders that were made of notes, if the wallet says which transactions were its own, in whatever order it names them', async () => {
    // A node lists under a market's account the transactions that name it. An order made of a note names no market:
    // it went through the engine's door for a wallet's own notes. The run made eight.
    const own = ring.filter((transaction) => transaction.groups[0]?.outer.data[0] === OWN_NOTES_DOOR);
    expect(own.length).toBe(8);
    const accounts = new Map(startingAccounts().map((account) => [decode.decode(account.address) as string, account.data]));
    const ledgerOf = (listed: readonly LedgerTransaction[]): EngineLedger => {
      const history = [...listed].reverse().map(({ signature, slot }) => ({ signature, slot, failed: false }));
      return {
        account: async (address: Address) => accounts.get(address) ?? null,
        async history(_: Address, limit: number, before?: string) {
          const from = before === undefined ? 0 : history.findIndex((entry) => entry.signature === before) + 1;
          return history.slice(from, from + limit);
        },
        transaction: async (signature: string) => ring.find((one) => one.signature === signature) ?? null,
      } as unknown as EngineLedger;
    };
    const whole = ledgerOf(ring);
    const market = ledgerOf(ring.filter((transaction) => !own.includes(transaction)));
    const service = ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(serviceSeed() as never)).shieldedAddress();
    const config = { program: GHOST, service, platform: service };
    const seen = (got: Awaited<ReturnType<typeof paid>>): string[] => got.notes.map((note) => [note.leaf, note.asset, note.amount, note.spent, note.signature, note.paidBack].join(' '));
    let lessUntold = 0;
    let spentByThem = 0;
    for (const who of wallets()) {
      const keys = keysOf(who);
      const all = await paid({ keys }, whole, config, mintOf('t300'));
      // Told of the eight, the newest first -- the other way round than they have to be read --, the reading of the
      // market's own history gives what the whole history gives: the same notes in the same order, the same spent.
      const told = await paid({ keys }, market, config, mintOf('t300'), { own: [...own].reverse().map((transaction) => transaction.signature) });
      expect(seen(told), who).toEqual(seen(all));
      expect([told.tokens, told.lamports, told.transactions], who).toEqual([all.tokens, all.lamports, ring.length]);
      // Not told, it reads the market's history alone: fewer transactions, and whatever those eight made or spent is
      // not known to it.
      const untold = await paid({ keys }, market, config, mintOf('t300'));
      expect(untold.transactions, who).toBe(ring.length - own.length);
      if (seen(untold).join('|') !== seen(all).join('|')) lessUntold += 1;
      spentByThem += all.notes.filter((note) => note.spent).length - untold.notes.filter((note) => note.spent).length;
    }
    // It matters: for some wallet of the run the market's history alone shows another picture, and notes that the
    // eight spent look unspent in it.
    expect(lessUntold).toBeGreaterThan(0);
    expect(spentByThem).toBeGreaterThan(0);
  });

  it('finds nothing in them as the ring made them: no output names its recipient, by its tag or by a key', async () => {
    for (const who of wallets()) {
      const keys = keysOf(who);
      const wallet = new Wallet({ identity: keys.address(), registry: new AssetRegistry(registry) });
      const report = await decryptTransactions({ wallet, keys, transactions: read });
      expect([wallet.utxos().length, report.storedUtxos], who).toEqual([0, 0]);
    }
  });

  it('leaves out a note whose number the registry does not hold, and says which number is missing', async () => {
    const bob = await readNotes(keysOf('bob'), read, []);
    const all = walletScan().filter((note) => note.wallet === 'bob');
    expect(bob.notes.map((note) => note.asset).every((asset) => asset === SOL_MINT)).toBe(true);
    expect(bob.notes.length).toBe(all.filter((note) => note.asset === 'sol').length);
    expect(bob.unknownNumbers).toEqual([...new Set(all.filter((note) => note.asset !== 'sol').map((note) => note.number))].sort((a, b) => (a < b ? -1 : 1)));
  });

  it('opens nothing with another wallet\'s key: what one wallet finds, no other finds', async () => {
    const seen = new Map<string, string>();
    for (const who of wallets()) {
      for (const note of (await readNotes(keysOf(who), read, registry)).notes) {
        expect(seen.get(note.hash), note.hash).toBeUndefined();
        seen.set(note.hash, who);
      }
    }
    expect(seen.size).toBe(27);
  });
});

if (!RUN) describe('the notes of a run of the engine, read with the pool\'s SDK for JavaScript', () => {
  it.skip(NO_RUN, () => {});
});
V62B_FILE_31
mkdir -p "$C/repo/shared/src/ghost-engine"
cat > "$C/repo/shared/src/ghost-engine/spend.ts" <<'V62B_FILE_32'
/**
 * An order made of a note a wallet holds in the GHOST engine's ring.
 *
 * What a market pays a wallet is a note of the shielded pool, in the
 * engine's ring: tokens an order bought, SOL a sale or a creator's fees
 * brought, an order paid back. To sell what it bought, a wallet spends such
 * a note into an order: one transaction of the pool that takes the note in,
 * makes an order note for the market's address with the order's terms on it,
 * and gives the rest back to the wallet. The service finds the order as it
 * finds every order, fills it by the rules of the launch profile, and pays
 * the address the terms name.
 *
 * Nobody but the note's owner can make that transaction. The pool takes it
 * with a proof that the note is in its tree, that it was not spent, that
 * what goes out is what came in, and that the owner signed this very
 * transaction: the signature is checked inside the proof and stands on no
 * ledger. The engine's program lends the ring's signature to such a
 * transaction and to nothing else of a wallet's (its instruction 3): it
 * reads no market and needs no proof of the engine's own. Since its
 * revision 7 it refuses two kinds of them all the same, by what the
 * instruction says: one that names a public transfer of a token, and one
 * with an output written as a note of the pool's default ring. Nothing in
 * this file makes either: the tokens of a launch stay in the pool.
 *
 * This file states the transaction exactly as the engine's own code does,
 * with the pool's SDK for JavaScript: the same commitments, the same
 * nullifier, the same hash of the private transaction and the same public
 * statement as the SDK for Rust gives for the same inputs
 * (`tests/ghost-engine-spend.test.ts` holds it against a run of the engine).
 * Three things it takes from whoever calls it, because a wallet does not
 * have them by itself:
 *
 *   - where the note is in the pool's tree and that its nullifier is in no
 *     tree yet (`NoteProofs`): the pool's indexer knows, or anybody who
 *     follows the ledger;
 *   - the proof (`Prove`): the pool's prover makes it, and the wallet's own
 *     key holder has to ask for it, because the prover needs the secret the
 *     wallet's nullifiers are made of. Whoever proves sees the note that is
 *     spent, what it becomes, and that secret: with it every spend of that
 *     wallet can be told from then on, though nobody can spend with it;
 *   - the owner's signature over the transaction's digest (`sign`).
 *
 * What is drawn at random (`seed`, `tags`) is passed in, so that a test can
 * build a transaction of a run again.
 *
 * The same door lets lamports out of the pool. A note of SOL is spent as
 * above, and the transaction names an amount and an address on the ledger:
 * the pool moves that many lamports from its own account to that address,
 * and what is left of the note is its owner's again as a note. Amount and
 * address are part of what the owner signs and of what is proved, so nobody
 * who carries the transaction can change either. Both stand on the ledger
 * in the clear: this is where what was confidential stops being so.
 */
import { type AccountMeta, type Address, type Instruction } from '@solana/kit';
import { getTreeAddress } from '@heliuslabs/spr/addresses';
import type { ProvedTransactProof, SpendProof } from '@heliuslabs/spr/client';
import { InstructionTag, TransactWithdrawal, encodeTransactInstructionData, ringTransactAccounts } from '@heliuslabs/spr/interface';
import { assemble, authorizeHiddenOwner, ringAuthAddress } from '@heliuslabs/spr/internal';
import type { ShieldedAddress, ShieldedPublicKey, ViewingKey, X25519PublicKey } from '@heliuslabs/spr/keypair';
import { AssetRegistry, Data, Mint, type ProofInputUtxo, type ProofOutputUtxo, SOL_MINT, SppProofInputs, createExternalData, createProofOutput, encryptConfidentialTransfer, outputBlindingSeed, transactOutputBlinding } from '@heliuslabs/spr/transaction';
import { withViewingKey } from './notes.js';
import { type MarketAddress, type OrderTerms, orderHash, termsBytes } from './order.js';

/** The engine's instruction for a transaction of the pool that a wallet makes of its own notes. */
export const OWN_NOTES_DOOR = 3;
/** The tree of the pool that every note of these markets is in. */
export const POOL_TREE = 0;
/** The shape of the proof: one note in, two out. A note that is spent whole leaves the second place empty. */
const OUTPUTS = 2;
/** The pool's own name for no token: what an empty place of a transaction holds. */
const NOTHING = '11111111111111111111111111111111' as Address;

/** An order made of a note: everything its maker decides and draws. */
export interface NoteOrder {
  /** The engine's program: the ring the note is in. */
  readonly program: Address;
  /** Who pays for the transaction and signs it on the ledger. It need not be the note's owner. */
  readonly payer: Address;
  /** The note the order is made of, as the pool's SDK takes a note to spend. */
  readonly spent: ProofInputUtxo;
  /** The pool's number for the note's token, where it is a token: a note names its token by it. SOL needs none. */
  readonly number?: bigint;
  /** Whose note it is: the rest of it goes back there. */
  readonly maker: ShieldedAddress;
  readonly market: MarketAddress;
  readonly terms: OrderTerms;
  /** How much of the note the order holds, in the note's own unit. */
  readonly amount: bigint;
  /** 32 bytes drawn for this transaction: the blindings of its notes come from them. */
  readonly seed: Uint8Array;
  /** The tag each note is published with: the order's, then the rest's. Drawn, so that they name nobody. */
  readonly tags: readonly [Uint8Array, Uint8Array];
  /** The pool takes the transaction until this time, in seconds of Unix time. */
  readonly expiryUnixTs: bigint;
}

/** The notes an order of a note makes: the order's note, the rest where there is one, and the places left empty. */
export interface NoteOrderOutputs {
  /** The notes that are made: one, or two. */
  readonly made: readonly ProofOutputUtxo[];
  /** `made`, and an empty place for each that the proof's shape has more. */
  readonly all: readonly ProofOutputUtxo[];
}

/** The token of a note as a note names it. The pool's SDK knows SOL by itself, and a token by the number it is told. */
function mintOf(held: ProofInputUtxo['utxo'], number: bigint | undefined): Mint {
  try {
    return held.mint ?? Mint.fromRegistry(new AssetRegistry(number === undefined ? [] : [[number, held.asset]]), held.asset);
  } catch {
    throw new RangeError('the pool\'s number for the note\'s token is not known');
  }
}

/**
 * The notes an order of a note makes. The order's note is the market's, of
 * the token the note is of, with the order's terms on it; the rest is the
 * maker's again. Their blindings come from the note's nullifier and the seed.
 */
export function noteOrderOutputs(order: NoteOrder): NoteOrderOutputs {
  const held = order.spent.utxo;
  if (order.amount <= 0n || order.amount > held.amount) throw new RangeError('an order holds some of the note it is made of, or all of it');
  if (order.seed.length !== 32) throw new RangeError('a seed is 32 bytes');
  const first = order.spent.nullifier();
  const seed = outputBlindingSeed(first, order.seed as never);
  const of = { asset: held.asset, mint: mintOf(held, order.number), ringProgramId: order.program };
  const made: ProofOutputUtxo[] = [
    createProofOutput({ ...of, ownerAddress: order.market.shielded, amount: order.amount, blinding: transactOutputBlinding(first, seed, 0), ringDataHash: orderHash(order.terms) as never, data: new Data([{ kind: 'ringData', bytes: termsBytes(order.terms) }]) }),
  ];
  const rest = held.amount - order.amount;
  if (rest > 0n) made.push(createProofOutput({ ...of, ownerAddress: order.maker, amount: rest, blinding: transactOutputBlinding(first, seed, 1) }));
  const all = [...made];
  while (all.length < OUTPUTS) all.push(createProofOutput({ asset: NOTHING, amount: 0n, blinding: transactOutputBlinding(first, seed, all.length), ringProgramId: order.program, compact: true }));
  return { made, all };
}

/** Lamports that leave the pool: everything whoever takes them out decides and draws. */
export interface NoteExit {
  /** The engine's program: the ring the note is in. */
  readonly program: Address;
  /** Who pays for the transaction and signs it on the ledger. It need not be the note's owner. */
  readonly payer: Address;
  /** The note of SOL that is spent, as the pool's SDK takes a note to spend. */
  readonly spent: ProofInputUtxo;
  /** Whose note it is: the rest of it goes back there, as a note. */
  readonly owner: ShieldedAddress;
  /** The address on the ledger that gets the lamports. Anybody sees it, and how much it gets. */
  readonly to: Address;
  /** How many lamports leave the pool. */
  readonly lamports: bigint;
  /** 32 bytes drawn for this transaction: the blinding of the rest comes from them. */
  readonly seed: Uint8Array;
  /** The tag the rest is published with. Drawn, so that it names nobody. */
  readonly tag: Uint8Array;
  /** The pool takes the transaction until this time, in seconds of Unix time. */
  readonly expiryUnixTs: bigint;
}

/**
 * The notes a transaction makes that takes lamports out: the rest of the
 * note, which is its owner's again, or none at all where the whole note
 * leaves.
 */
export function noteExitOutputs(exit: NoteExit): NoteOrderOutputs {
  const held = exit.spent.utxo;
  if (String(held.asset) !== String(SOL_MINT)) throw new RangeError('what leaves the pool here is lamports: the note has to be of SOL');
  if (exit.lamports <= 0n || exit.lamports > held.amount) throw new RangeError('some of the note leaves the pool, or all of it');
  if (exit.seed.length !== 32) throw new RangeError('a seed is 32 bytes');
  const first = exit.spent.nullifier();
  const seed = outputBlindingSeed(first, exit.seed as never);
  const made: ProofOutputUtxo[] = [];
  const rest = held.amount - exit.lamports;
  if (rest > 0n) made.push(createProofOutput({ asset: held.asset, mint: mintOf(held, undefined), ringProgramId: exit.program, ownerAddress: exit.owner, amount: rest, blinding: transactOutputBlinding(first, seed, 0) }));
  const all = [...made];
  while (all.length < OUTPUTS) all.push(createProofOutput({ asset: NOTHING, amount: 0n, blinding: transactOutputBlinding(first, seed, all.length), ringProgramId: exit.program, compact: true }));
  return { made, all };
}

/** What is published of the notes that are made: the key of the transaction, a salt, and each note's bytes. */
export interface Sealed {
  readonly key: X25519PublicKey;
  readonly salt: Uint8Array;
  /** One for each note that is made, in their order. */
  readonly bodies: readonly Uint8Array[];
}

/**
 * Encrypts the notes that are made, each to whoever it is for, under the key
 * of this transaction. The pool's own encoding carries the recipient's
 * viewing key in the clear, which would name whoever is paid to anybody who
 * knows her address. The engine writes the transaction's key in its place,
 * which the instruction publishes anyway; a recipient does not need her own
 * key there to open the note.
 */
export function seal(tx: ViewingKey, made: readonly ProofOutputUtxo[]): Sealed {
  const encrypted = encryptConfidentialTransfer(tx, { outputs: made });
  if (encrypted.payload.length !== made.length) throw new Error('the pool\'s SDK encrypted another number of notes than it was given');
  return {
    key: encrypted.txViewingPublicKey,
    salt: encrypted.salt,
    bodies: encrypted.payload.map((slot) => {
      if (slot === undefined) throw new Error('the pool\'s SDK left a note without its bytes');
      return withViewingKey(slot.data, encrypted.txViewingPublicKey);
    }),
  };
}

/** What the pool's SDK takes to state the transaction of an order made of a note. */
export function noteOrderInputs(order: NoteOrder, outputs: NoteOrderOutputs, sealed: Sealed): SppProofInputs {
  if (sealed.bodies.length !== outputs.made.length) throw new RangeError('one body for each note that is made');
  const tags = outputs.made.map((_, i) => {
    const tag = order.tags[i];
    if (tag === undefined || tag.length !== 32) throw new RangeError('a tag is 32 bytes');
    return tag;
  });
  const externalData = createExternalData({
    instructionDiscriminator: InstructionTag.ringTransact,
    expiryUnixTs: order.expiryUnixTs,
    txViewingPublicKey: sealed.key,
    salt: sealed.salt as never,
    interfaceTransfers: [],
    outputs: outputs.made.map((output, i) => ({ utxoHash: output.hash(POOL_TREE), ownerTag: { kind: 'inline' as const, value: tags[i] as never }, data: sealed.bodies[i] ?? new Uint8Array() })),
    resolvedOwnerTags: tags as never,
    messages: [],
  });
  return new SppProofInputs({ payer: order.payer, inputUtxos: [order.spent], outputs: outputs.all, externalData, blindingSeed: order.seed as never, outputTreeId: POOL_TREE });
}

/**
 * What the pool's SDK takes to state the transaction that takes lamports
 * out. The amount and the address are in what the owner signs and in what is
 * proved: the pool moves that many lamports to that address, or nothing.
 */
export function noteExitInputs(exit: NoteExit, outputs: NoteOrderOutputs, sealed: Sealed): SppProofInputs {
  if (sealed.bodies.length !== outputs.made.length) throw new RangeError('one body for each note that is made');
  if (exit.tag.length !== 32) throw new RangeError('a tag is 32 bytes');
  const tags = outputs.made.map(() => exit.tag);
  const externalData = createExternalData({
    instructionDiscriminator: InstructionTag.ringTransact,
    expiryUnixTs: exit.expiryUnixTs,
    txViewingPublicKey: sealed.key,
    salt: sealed.salt as never,
    interfaceTransfers: [{ kind: 'sol', isDeposit: false, amount: exit.lamports, userSolAccount: exit.to as never }],
    outputs: outputs.made.map((output, i) => ({ utxoHash: output.hash(POOL_TREE), ownerTag: { kind: 'inline' as const, value: tags[i] as never }, data: sealed.bodies[i] ?? new Uint8Array() })),
    resolvedOwnerTags: tags as never,
    messages: [],
  });
  return new SppProofInputs({ payer: exit.payer, inputUtxos: [exit.spent], outputs: outputs.all, externalData, blindingSeed: exit.seed as never, outputTreeId: POOL_TREE });
}

/** Where a note is in the pool's tree, and that its nullifier is in no tree yet: what the pool's indexer hands out. */
export type NoteProofs = (note: { readonly hash: Uint8Array; readonly nullifier: Uint8Array; readonly leaf: bigint }) => Promise<SpendProof>;

/** What the pool's SDK assembled for a prover: the statement, and what proves it. */
export type Assembled = ReturnType<typeof assemble>;

/**
 * The proof of the pool for what was assembled, as the instruction carries it. What was assembled lacks the secret
 * the nullifiers of the wallet's notes are made of: whoever holds the wallet's keys puts it in and asks the pool's
 * prover. So the prover sees the note that is spent, what it becomes, and that secret.
 */
export type Prove = (assembled: Assembled) => Promise<ProvedTransactProof>;

/** The owner of a note, as far as a transaction needs her: her key, and her signature over a digest. */
export interface NoteOwner {
  readonly signingPublicKey: ShieldedPublicKey;
  /** Her Ed25519 signature over these bytes, as they are: 64 bytes. */
  sign(message: Uint8Array): Promise<Uint8Array>;
}

/**
 * States the transaction: the note is in the tree at a root the pool still
 * remembers, its nullifier is in no tree, and its owner signed the digest of
 * this very transaction. The signature goes into the proof and nowhere else.
 */
export async function assembleNoteOrder(inputs: SppProofInputs, program: Address, owner: NoteOwner, proof: SpendProof): Promise<Assembled> {
  const authorization = await authorizeHiddenOwner(inputs, { signingPublicKey: () => owner.signingPublicKey, sign: async (message: Uint8Array) => (await owner.sign(message)) as never });
  return assemble(inputs, [proof], [], { kind: 'anonymousRingEddsa', ring: program, authorization });
}

/**
 * The engine's instruction that carries the transaction: its byte for a
 * wallet's own notes, the pool's byte for a transaction of a ring, and the
 * pool's data. Its accounts are the pool's own for such a transaction, and
 * the payer is the only one that signs.
 */
export async function noteOrderInstruction(program: Address, payer: Address, assembled: Assembled, proof: ProvedTransactProof): Promise<Instruction> {
  return carried(program, payer, assembled, proof);
}

/**
 * The engine's instruction that carries a transaction which takes lamports
 * out: the same as for an order, with two accounts more at its end, the
 * pool's own account of lamports and the address that gets them.
 */
export async function noteExitInstruction(program: Address, payer: Address, assembled: Assembled, proof: ProvedTransactProof, to: Address): Promise<Instruction> {
  return carried(program, payer, assembled, proof, to);
}

async function carried(program: Address, payer: Address, assembled: Assembled, proof: ProvedTransactProof, to?: Address): Promise<Instruction> {
  const data = assembled.withProof(proof);
  const tree = getTreeAddress(POOL_TREE);
  const listed = await ringTransactAccounts({
    payer: { address: payer } as never,
    inputTrees: [tree],
    outputTree: tree,
    ringAuth: await ringAuthAddress(program),
    inputs: data.inputs,
    treeContexts: data.treeContexts,
    ...(to === undefined ? {} : { withdrawal: TransactWithdrawal.sol({ recipient: to as never }) }),
  });
  const accounts: AccountMeta[] = listed.map((a) => ({ address: a.address, role: a.role }));
  return { programAddress: program, accounts, data: Uint8Array.of(OWN_NOTES_DOOR, InstructionTag.ringTransact, ...encodeTransactInstructionData(data)) };
}
V62B_FILE_32
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-tree.ts" <<'V62B_FILE_33'
/**
 * The shielded pool's tree, for the tests: where a note is in it, and that
 * a nullifier is in no tree yet.
 *
 * A wallet that spends a note has to show the pool where the note is in its
 * tree. On a real network the pool's indexer hands that out. A test has no
 * indexer, so this file stands in for one: it takes every leaf of the tree in
 * its order and computes what an indexer would answer. Nothing here is
 * shipped with the site, and nothing here is a test.
 *
 * The tree of notes is a Poseidon tree of height 32 whose empty leaf is 32
 * zero bytes. The tree of nullifiers is one of height 40 that holds ranges:
 * it starts with the one range from 0 to the largest element, and stays so
 * until the pool's queue of spent nullifiers is worked into it. Nothing in
 * these tests does that, so absence is shown against the tree as it starts;
 * `absent` refuses any other.
 */
import type { SpendProof } from '@heliuslabs/spr/client';
import { InstructionTag, decodeTreeHeadRoots } from '@heliuslabs/spr/interface';
import { decodeRingDepositInstructionData } from '@heliuslabs/spr/internal';
import { poseidon } from '@heliuslabs/spr/keypair';
import { type Address, getAddressEncoder } from '@solana/kit';
import { type EngineLedger, HISTORY_PAGE } from '../shared/src/ghost-engine/flows.js';
import { readTransact } from '../shared/src/ghost-engine/notes.js';
import { SOL_ASSET, depositNoteHash, ringElement } from '../shared/src/ghost-engine/order.js';
import type { NoteProofs } from '../shared/src/ghost-engine/spend.js';

export const STATE_TREE_HEIGHT = 32;
export const NULLIFIER_TREE_HEIGHT = 40;
/** The order of the field the pool computes in. */
const FIELD = 21888242871839275222246405745257275088548364400416034343698204186575808495617n;

const hex = (bytes: Uint8Array): string => Buffer.from(bytes).toString('hex');
const element = (n: bigint): Uint8Array => new Uint8Array(Buffer.from(n.toString(16).padStart(64, '0'), 'hex'));
const pair = (left: Uint8Array, right: Uint8Array): Uint8Array => poseidon([left as never, right as never]);

/** The root of an empty tree of each height: of 0 the empty leaf itself. Poseidon must be initialized. */
function emptyRoots(): Uint8Array[] {
  const out: Uint8Array[] = [new Uint8Array(32)];
  for (let level = 0; level < NULLIFIER_TREE_HEIGHT; level++) out.push(pair(out[level] as Uint8Array, out[level] as Uint8Array));
  return out;
}

/** The way from a leaf to the root of the tree of notes that holds these leaves and no other: a sibling for each level, and the root. */
export function stateProof(leaves: readonly Uint8Array[], index: number): { readonly path: Uint8Array[]; readonly root: Uint8Array } {
  if (!Number.isInteger(index) || index < 0 || index >= leaves.length) throw new RangeError('the tree has no such leaf');
  const empty = emptyRoots();
  let level: Uint8Array[] = [...leaves];
  let at = index;
  const path: Uint8Array[] = [];
  for (let height = 0; height < STATE_TREE_HEIGHT; height++) {
    path.push(level[at ^ 1] ?? (empty[height] as Uint8Array));
    const above: Uint8Array[] = [];
    for (let i = 0; i < level.length; i += 2) above.push(pair(level[i] as Uint8Array, level[i + 1] ?? (empty[height] as Uint8Array)));
    level = above;
    at >>= 1;
  }
  return { path, root: level[0] as Uint8Array };
}

/** The root of the tree of nullifiers as it starts: one range, from 0 to the largest element. */
export function emptyNullifierRoot(): Uint8Array {
  const empty = emptyRoots();
  let node = pair(element(0n), element(FIELD - 1n));
  for (let height = 0; height < NULLIFIER_TREE_HEIGHT; height++) node = pair(node, empty[height] as Uint8Array);
  return node;
}

/**
 * What a wallet hands the pool's SDK for a note it spends: where the note is
 * in the tree of notes that holds `leaves`, at the root the pool keeps at
 * `stateRootIndex` of its history, and that its nullifier is in no tree.
 * `nullifierRoot` is the root the pool's tree account holds: it has to be the
 * root the tree of nullifiers starts with.
 */
export function spendProof(tree: Address, leaves: readonly Uint8Array[], note: { readonly hash: Uint8Array; readonly nullifier: Uint8Array; readonly leaf: bigint }, stateRootIndex: number, nullifierRoot: Uint8Array): SpendProof {
  const index = Number(note.leaf);
  if (hex(leaves[index] ?? new Uint8Array()) !== hex(note.hash)) throw new RangeError('the note is not the leaf of the tree at its place');
  const start = emptyNullifierRoot();
  if (hex(nullifierRoot) !== hex(start)) throw new RangeError('the tree of nullifiers is no longer as it started: this stand-in for an indexer cannot show that a nullifier is not in it');
  const { path, root } = stateProof(leaves, index);
  const merkleContext = { treeType: 0, tree };
  const empty = emptyRoots();
  return {
    state: { leaf: note.hash as never, merkleContext, path: path as never, leafIndex: note.leaf, root: root as never, rootSeq: 0n, rootIndex: stateRootIndex },
    nullifier: {
      leaf: note.nullifier as never, merkleContext, path: empty.slice(0, NULLIFIER_TREE_HEIGHT) as never,
      lowElement: element(0n) as never, lowElementIndex: 0n, highElement: element(FIELD - 1n) as never, highElementIndex: 0n, root: start as never, rootSeq: 0n, rootIndex: 0,
    },
  };
}

/**
 * Every leaf of the pool's tree, in its order, read from a ledger: the
 * transactions that name the tree's account, the oldest first, and in each
 * the instructions of the pool that add notes. A deposit into the engine's
 * ring adds a note for each of its entries, and what the deposit publishes
 * says which; a transaction of a ring adds the notes it publishes. An
 * instruction that changes the tree in a way this file does not read stops
 * it: the tree would no longer be the pool's.
 */
export async function leavesOnLedger(ledger: Pick<EngineLedger, 'history' | 'transaction'>, pool: Address, program: Address, tree: Address): Promise<Uint8Array[]> {
  const signatures: string[] = [];
  for (let before: string | undefined; ; ) {
    const entries = await ledger.history(tree, HISTORY_PAGE, before);
    for (const entry of entries) if (!entry.failed) signatures.push(entry.signature);
    const last = entries[entries.length - 1];
    if (last === undefined || entries.length < HISTORY_PAGE) break;
    before = last.signature;
  }
  const ring = ringElement(program);
  const bytes = getAddressEncoder();
  const leaves: Uint8Array[] = [];
  for (const signature of signatures.reverse()) {
    const transaction = await ledger.transaction(signature);
    if (transaction === null) throw new Error(`the ledger listed ${signature} and does not hand it out`);
    for (const group of transaction.groups) {
      for (const instruction of [group.outer, ...group.inner]) {
        if (instruction.program !== pool) continue;
        const kind = instruction.data[0];
        if (kind === InstructionTag.ringDeposit) {
          // Its accounts: the tree, the depositor, the ring's address, the pool; two more where it holds SOL; then
          // four for each token, the second of them the mint.
          const deposit = decodeRingDepositInstructionData(instruction.data.subarray(1));
          const tokensFrom = 4 + (deposit.assets.some((asset) => asset.kind === 'sol') ? 2 : 0);
          for (const entry of deposit.deposits) {
            const asset = deposit.assets[entry.assetIndex];
            if (asset === undefined) throw new Error('a deposit names a token it does not list');
            const token = deposit.assets.slice(0, entry.assetIndex).filter((one) => one.kind === 'spl').length;
            const mint = asset.kind === 'sol' ? undefined : instruction.accounts[tokensFrom + 4 * token + 1];
            if (asset.kind !== 'sol' && mint === undefined) throw new Error('a deposit of a token does not name its mint where the pool reads it');
            leaves.push(depositNoteHash(ring, mint === undefined ? SOL_ASSET : new Uint8Array(bytes.encode(mint)), entry.amount, entry.ringDataHash, entry.ownerUtxoHash));
          }
        } else if (kind === InstructionTag.ringTransact) {
          const transact = readTransact(instruction.data, []);
          if (transact === null) throw new Error('a transaction of a ring could not be read');
          for (const output of transact.outputs) leaves.push(output.hash);
        } else if (kind === InstructionTag.deposit || kind === InstructionTag.transact || kind === InstructionTag.mergeTransact || kind === InstructionTag.ringMergeTransact || kind === InstructionTag.ringAuthorityTransact) {
          throw new Error(`the tree was changed by an instruction of the pool this stand-in for an indexer does not read: ${kind}`);
        }
      }
    }
  }
  return leaves;
}

/**
 * What an indexer of the pool would hand a wallet for a note it spends, made
 * from a ledger: the tree is read whole, and it has to be the pool's own --
 * its root is the newest root the pool's tree account holds. A transaction
 * that lands between the two readings makes them differ, so they are read
 * again a few times before this gives up.
 */
export function proofsOnLedger(ledger: Pick<EngineLedger, 'history' | 'transaction' | 'account'>, pool: Address, program: Address, tree: Address): NoteProofs {
  return async (note) => {
    for (let tries = 0; ; tries++) {
      const account = await ledger.account(tree);
      if (account === null) throw new Error('the ledger has no tree of the pool');
      const head = decodeTreeHeadRoots(account);
      const leaves = await leavesOnLedger(ledger, pool, program, tree);
      const index = Number(note.leaf);
      if (index < leaves.length && hex(stateProof(leaves, index).root) === hex(head.stateRoot)) return spendProof(tree, leaves, note, head.stateRootIndex, head.nullifierRoot);
      if (tries === 4) throw new Error(`the tree read from the ledger (${leaves.length} leaves) is not the tree the pool's account holds`);
      await new Promise((resolve) => setTimeout(resolve, 500));
    }
  };
}
V62B_FILE_33
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-spend.test.ts" <<'V62B_FILE_34'
/**
 * An order made of a note a wallet holds (`shared/src/ghost-engine/spend.ts`), on paper:
 *
 *   - what such an order makes of a note, and what it refuses;
 *   - what is published of the notes it makes: each under the key of the transaction, and no recipient's key;
 *   - and, where `GHOST_ENGINE_RUN` names a run of the engine: every order of the run that was made of a note,
 *     stated here again with the pool's SDK for JavaScript from what its maker knew. The run's own test made
 *     them with the pool's SDK for Rust. What is held against the run: the note that is spent and its
 *     nullifier, the notes that are made, the tags, the hash of the private transaction, the accounts, and the
 *     whole instruction but for its proof. Where the run's pool took a stand-in for a proof, that stand-in
 *     begins with the hash of the public statement, and the statement made here has to be that one too;
 *   - and, where `GHOST_ENGINE_PROVER` names the pool's prover: each of those statements is proved again, asked
 *     for from here as a wallet would ask, through its maker's own key holder. The pool's prover answers only
 *     for a statement its circuit accepts with what it was handed: the note, its place in the tree, the maker's
 *     signature, her nullifier secret. What it answers has to be a proof made with the pinned key, and the
 *     instruction that carries it the run's but for the proof.
 */
import { getTreeAddress } from '@heliuslabs/spr/addresses';
import { compressProof } from '@heliuslabs/spr/client';
import { decodeSplAssetRegistry, decodeTreeHeadRoots } from '@heliuslabs/spr/interface';
import { ProverClient } from '@heliuslabs/spr/internal';
import { ShieldedKeypair, SigningKey, X25519PublicKey, initializePoseidon } from '@heliuslabs/spr/keypair';
import { AssetRegistry, Mint, ProofInputUtxo, SOL_MINT, type SppProofInputs, Utxo } from '@heliuslabs/spr/transaction';
import { LocalKeys } from '@heliuslabs/spr/wallet';
import { AccountRole, type Address, getAddressDecoder, getBase58Encoder } from '@solana/kit';
import { beforeAll, describe, expect, it } from 'vitest';
import { readTransact } from '../shared/src/ghost-engine/notes.js';
import { type OrderTerms, marketAddress } from '../shared/src/ghost-engine/order.js';
import { type NoteExit, type NoteOrder, OWN_NOTES_DOOR, assembleNoteOrder, noteExitInputs, noteExitInstruction, noteExitOutputs, noteOrderInputs, noteOrderInstruction, noteOrderOutputs, seal } from '../shared/src/ghost-engine/spend.js';
import { decompileMessage } from '../shared/src/tx.js';
import { RUN, STAND_IN_PROVER, accountAfter, fixtureBytes, hex, instructionData, leaves, markets, roles, same, script, serviceSeed, startingAccounts, transaction, unhex, walletSeeds } from './ghost-engine-run.js';
import { emptyNullifierRoot, spendProof, stateProof } from './ghost-engine-tree.js';

/** Where the pool's prover is, if this test is to ask it. Nothing, or the name of no prover: it asks nobody. */
const PROVER = process.env['GHOST_ENGINE_PROVER'] || undefined;
const ASKS = PROVER !== undefined && PROVER !== STAND_IN_PROVER;

const decode = getAddressDecoder();
const GHOST = decode.decode(new Uint8Array(32).fill(84));
const POOL = 'ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW' as Address;
const filled = (length: number, byte: number): Uint8Array => new Uint8Array(length).fill(byte);
const keypair = (seed: Uint8Array): { readonly key: SigningKey; readonly pair: ShieldedKeypair } => {
  const key = SigningKey.fromEd25519Bytes(seed as never);
  return { key, pair: ShieldedKeypair.fromKeypair(key) };
};

/** What follows the notes and the messages in the pool's data for a transact: the hash of the private transaction, the circuit, the proof, the notes spent and the roots they are shown against. */
function endOf(data: Uint8Array): { readonly privateTxHash: Uint8Array; readonly kind: number; readonly proofAt: number; readonly rootIndex: number } {
  let at = 1 + 8 + 33 + 16;
  const one = (): number => data[at++] ?? 0;
  const two = (): number => (data[at++] ?? 0) | ((data[at++] ?? 0) << 8);
  for (let n = one(); n > 0; n--) {
    const leg = one();
    at += 8 + (leg >= 2 ? 1 : 0);
  }
  for (let i = 0; i < 2; i++) if (one() === 1) at += 32;
  for (let n = one(); n > 0; n--) {
    at += 32;
    const how = one();
    at += how === 0 ? 32 : 1;
    if (one() === 1) {
      const size = two();
      at += size;
    }
  }
  for (let n = one(); n > 0; n--) {
    at += 32;
    const size = two();
    at += size;
  }
  const privateTxHash = data.subarray(at, at + 32);
  at += 32;
  const kind = two();
  at += 3 + ([0, 0, 0, 97, 40, 40, 137, 96, 136][kind] ?? 0);
  const proofAt = at;
  at += 192;
  // One note spent: its nullifier and the tree it is in; then one tree: the place of its root of notes, and of its root of nullifiers.
  at += 1 + 33 + 1;
  return { privateTxHash, kind, proofAt, rootIndex: two() };
}

describe('an order made of a note', () => {
  const maker = keypair(filled(32, 31));
  const service = keypair(filled(32, 90));
  const mint = decode.decode(filled(32, 71));
  let market: Awaited<ReturnType<typeof marketAddress>>;
  let spent: ProofInputUtxo;
  const terms = (): OrderTerms => ({ side: 'sell', limit: 35_000_000n, lastSlot: 9_000n, nonce: 42n, pay: maker.pair.shieldedAddress() });
  const order = (amount: bigint, more: Partial<NoteOrder> = {}): NoteOrder => ({
    program: GHOST, payer: decode.decode(filled(32, 3)), spent, maker: maker.pair.shieldedAddress(), market, terms: terms(), amount, seed: Uint8Array.of(0, ...filled(31, 5)), tags: [Uint8Array.of(0, ...filled(31, 6)), Uint8Array.of(0, ...filled(31, 7))], expiryUnixTs: 1_900_000_000n, ...more,
  });

  beforeAll(async () => {
    await initializePoseidon();
    market = await marketAddress(GHOST, mint, service.pair.shieldedAddress().viewingPublicKey.toBytes());
    const registry = new AssetRegistry([[5n, mint]]);
    spent = ProofInputUtxo.fromKeypair(new Utxo({ owner: maker.pair.shieldedAddress().signingPublicKey, asset: mint, mint: Mint.fromRegistry(registry, mint), amount: 1_000_000n, blinding: Uint8Array.of(0, ...filled(31, 9)) as never, ringProgramId: GHOST }), maker.pair);
  });

  it('makes the market an order note of the note\'s own token with the terms on it, gives the rest back to its maker, and leaves empty what the proof has more', () => {
    const part = noteOrderOutputs(order(400_000n));
    expect([part.made.length, part.all.length]).toEqual([2, 2]);
    expect(part.made.map((note) => [note.asset, note.amount, note.ringProgramId, note.isDummy()])).toEqual([[mint, 400_000n, GHOST, false], [mint, 600_000n, GHOST, false]]);
    expect(hex(part.made[0]?.ownerAddress?.toBytes() ?? new Uint8Array())).toBe(hex(market.shielded.toBytes()));
    expect(hex(part.made[1]?.ownerAddress?.toBytes() ?? new Uint8Array())).toBe(hex(maker.pair.shieldedAddress().toBytes()));
    // The order note carries the terms, and commits to them; the rest carries nothing.
    expect(part.made[0]?.data.ringData()?.length).toBe(25);
    expect(part.made[0]?.ringDataHash).toBeDefined();
    expect([part.made[1]?.data.isEmpty(), part.made[1]?.ringDataHash]).toEqual([true, undefined]);
    // A note that is spent whole makes one note, and the second place of the proof is empty and holds nothing.
    const whole = noteOrderOutputs(order(1_000_000n));
    expect([whole.made.length, whole.all.length, whole.all[1]?.isDummy(), whole.all[1]?.isCompact(), whole.all[1]?.amount]).toEqual([1, 2, true, true, 0n]);
    // Another seed, another note: nothing of what is made is the same.
    const other = noteOrderOutputs(order(400_000n, { seed: Uint8Array.of(0, ...filled(31, 8)) }));
    expect(hex(other.made[0]?.hash(0) ?? new Uint8Array())).not.toBe(hex(part.made[0]?.hash(0) ?? new Uint8Array()));
    expect(hex(other.made[1]?.hash(0) ?? new Uint8Array())).not.toBe(hex(part.made[1]?.hash(0) ?? new Uint8Array()));
  });

  it('refuses an order of nothing, of more than the note holds, and a seed or a tag that is not 32 bytes', () => {
    for (const amount of [0n, -1n, 1_000_001n]) expect(() => noteOrderOutputs(order(amount))).toThrow(RangeError);
    expect(() => noteOrderOutputs(order(1n, { seed: filled(31, 5) }))).toThrow(RangeError);
    const made = noteOrderOutputs(order(400_000n));
    const sealed = seal(maker.pair.transactionViewingKey(spent.nullifier()), made.made);
    expect(() => noteOrderInputs(order(400_000n, { tags: [filled(31, 6), filled(32, 7)] }), made, sealed)).toThrow(RangeError);
    expect(() => noteOrderInputs(order(400_000n), made, { ...sealed, bodies: sealed.bodies.slice(0, 1) })).toThrow(RangeError);
  });

  it('publishes each note under the key of the transaction, and no recipient\'s key in the clear', () => {
    const made = noteOrderOutputs(order(400_000n));
    const sealed = seal(maker.pair.transactionViewingKey(spent.nullifier()), made.made);
    expect(sealed.bodies.length).toBe(2);
    const key = hex(sealed.key.toBytes());
    for (const body of sealed.bodies) {
      expect(hex(body.subarray(6, 39))).toBe(key);
      // Neither the market's viewing key, which is the service's, nor the maker's stands anywhere in what is published.
      for (const who of [service, maker]) expect(hex(body).includes(hex(who.pair.shieldedAddress().viewingPublicKey.toBytes()))).toBe(false);
    }
    // The key of a transaction is the maker's for the note that is spent first: another note, another key.
    expect(key).not.toBe(hex(maker.pair.transactionViewingKey(filled(32, 1) as never).publicKey().toBytes()));
    // What is stated holds the notes that are made and the place that is empty, and commits to what is published.
    const inputs = noteOrderInputs(order(400_000n), made, sealed);
    expect(inputs.checkShape()).toEqual({ inputs: 1, outputs: 2 });
    const again = noteOrderInputs(order(400_000n), made, { ...sealed, bodies: [sealed.bodies[0] as Uint8Array, Uint8Array.of(...(sealed.bodies[1] as Uint8Array).subarray(0, 60), 0xff ^ ((sealed.bodies[1] as Uint8Array)[60] ?? 0), ...(sealed.bodies[1] as Uint8Array).subarray(61))] });
    expect(hex(again.privateTxHash())).toBe(hex(inputs.privateTxHash()));
    expect(hex(again.messageHash())).not.toBe(hex(inputs.messageHash()));
  });
});

describe('lamports that leave the pool', () => {
  const owner = keypair(filled(32, 31));
  const payer = decode.decode(filled(32, 3));
  const to = decode.decode(filled(32, 0x60));
  let spent: ProofInputUtxo;
  const exit = (lamports: bigint, more: Partial<NoteExit> = {}): NoteExit => ({
    program: GHOST, payer, spent, owner: owner.pair.shieldedAddress(), to, lamports, seed: Uint8Array.of(0, ...filled(31, 5)), tag: Uint8Array.of(0, ...filled(31, 6)), expiryUnixTs: 1_900_000_000n, ...more,
  });
  const stated = (one: NoteExit): SppProofInputs => {
    const made = noteExitOutputs(one);
    return noteExitInputs(one, made, seal(owner.pair.transactionViewingKey(one.spent.nullifier()), made.made));
  };

  beforeAll(async () => {
    await initializePoseidon();
    spent = ProofInputUtxo.fromKeypair(new Utxo({ owner: owner.pair.shieldedAddress().signingPublicKey, asset: SOL_MINT, mint: Mint.fromRegistry(new AssetRegistry([]), SOL_MINT), amount: 1_000_000_000n, blinding: Uint8Array.of(0, ...filled(31, 9)) as never, ringProgramId: GHOST }), owner.pair);
  });

  it('gives the rest back to the note\'s owner as a note of SOL in the engine\'s ring, and makes no note at all where the whole note leaves', () => {
    const part = noteExitOutputs(exit(400_000_000n));
    expect([part.made.length, part.all.length]).toEqual([1, 2]);
    expect(part.made.map((note) => [note.asset, note.amount, note.ringProgramId, note.isDummy(), note.data.isEmpty(), note.ringDataHash])).toEqual([[SOL_MINT, 600_000_000n, GHOST, false, true, undefined]]);
    expect(hex(part.made[0]?.ownerAddress?.toBytes() ?? new Uint8Array())).toBe(hex(owner.pair.shieldedAddress().toBytes()));
    expect([part.all[1]?.isDummy(), part.all[1]?.isCompact(), part.all[1]?.amount]).toEqual([true, true, 0n]);
    // The whole note: nothing is made, and both places of the proof are empty.
    const whole = noteExitOutputs(exit(1_000_000_000n));
    expect([whole.made.length, whole.all.map((note) => [note.isDummy(), note.isCompact(), note.amount])]).toEqual([0, [[true, true, 0n], [true, true, 0n]]]);
    // Another seed, another rest.
    const other = noteExitOutputs(exit(400_000_000n, { seed: Uint8Array.of(0, ...filled(31, 8)) }));
    expect(hex(other.made[0]?.hash(0) ?? new Uint8Array())).not.toBe(hex(part.made[0]?.hash(0) ?? new Uint8Array()));
  });

  it('refuses a note that is not of SOL, nothing, more than the note holds, and a seed or a tag that is not 32 bytes', () => {
    for (const lamports of [0n, -1n, 1_000_000_001n]) expect(() => noteExitOutputs(exit(lamports))).toThrow(RangeError);
    expect(() => noteExitOutputs(exit(1n, { seed: filled(31, 5) }))).toThrow(RangeError);
    const mint = decode.decode(filled(32, 71));
    const token = ProofInputUtxo.fromKeypair(new Utxo({ owner: owner.pair.shieldedAddress().signingPublicKey, asset: mint, mint: Mint.fromRegistry(new AssetRegistry([[5n, mint]]), mint), amount: 1_000_000n, blinding: Uint8Array.of(0, ...filled(31, 9)) as never, ringProgramId: GHOST }), owner.pair);
    expect(() => noteExitOutputs(exit(1n, { spent: token }))).toThrow(RangeError);
    const made = noteExitOutputs(exit(400_000_000n));
    const sealed = seal(owner.pair.transactionViewingKey(spent.nullifier()), made.made);
    expect(() => noteExitInputs(exit(400_000_000n, { tag: filled(31, 6) }), made, sealed)).toThrow(RangeError);
    expect(() => noteExitInputs(exit(400_000_000n), made, { ...sealed, bodies: [] })).toThrow(RangeError);
  });

  it('puts the amount and the address into what the owner signs: another amount or another address is another digest, and the same notes', () => {
    const one = stated(exit(400_000_000n));
    expect(one.checkShape()).toEqual({ inputs: 1, outputs: 2 });
    expect(one.externalData.interfaceTransfers).toEqual([{ kind: 'sol', isDeposit: false, amount: 400_000_000n, userSolAccount: to }]);
    // What is stated is a transaction of a ring, the pool's byte 19, as the instruction carries it; the pool is to
    // take it by the time that was named; and the one note it makes is published under the tag drawn for it.
    expect([one.externalData.instructionDiscriminator, one.externalData.expiryUnixTs]).toEqual([19, 1_900_000_000n]);
    expect(one.externalData.outputs.map((output) => [output.ownerTag.kind, hex(output.ownerTag.kind === 'inline' ? output.ownerTag.value : new Uint8Array())])).toEqual([['inline', hex(Uint8Array.of(0, ...filled(31, 6)))]]);
    // The same again, with the same salt and the same bytes published: only what is named differs.
    const made = noteExitOutputs(exit(400_000_000n));
    const sealed = seal(owner.pair.transactionViewingKey(spent.nullifier()), made.made);
    const a = noteExitInputs(exit(400_000_000n), made, sealed);
    const elsewhere = noteExitInputs(exit(400_000_000n, { to: decode.decode(filled(32, 0x62)) }), made, sealed);
    expect(hex(elsewhere.privateTxHash())).toBe(hex(a.privateTxHash()));
    expect(hex(elsewhere.externalData.hash())).not.toBe(hex(a.externalData.hash()));
    expect(hex(elsewhere.messageHash())).not.toBe(hex(a.messageHash()));
    // A lamport more to the same address, with the rest as it was stated: another digest again.
    const more = noteExitInputs({ ...exit(400_000_000n), lamports: 400_000_001n }, made, sealed);
    expect(hex(more.externalData.hash())).not.toBe(hex(a.externalData.hash()));
    expect(hex(more.messageHash())).not.toBe(hex(a.messageHash()));
    // And a later hour for the pool to take it by.
    const later = noteExitInputs(exit(400_000_000n, { expiryUnixTs: 1_900_000_001n }), made, sealed);
    expect(hex(later.messageHash())).not.toBe(hex(a.messageHash()));
  });

  it('is carried by the engine\'s instruction for a wallet\'s own notes, with the pool\'s account of lamports and the address after the accounts of an order', async () => {
    const tree = getTreeAddress(0);
    const sign = async (message: Uint8Array): Promise<Uint8Array> => owner.key.sign(message);
    const proof = { a: filled(32, 0xa1), b: filled(128, 0xb2), c: filled(32, 0xc3), commitment: filled(32, 0xd4), commitmentPok: filled(32, 0xe5) } as never;
    const built = async (one: NoteExit): Promise<Awaited<ReturnType<typeof noteExitInstruction>>> => {
      const inputs = stated(one);
      const where = spendProof(tree, [one.spent.hash()], { hash: one.spent.hash(), nullifier: one.spent.nullifier(), leaf: 0n }, 3, emptyNullifierRoot());
      return noteExitInstruction(GHOST, payer, await assembleNoteOrder(inputs, GHOST, { signingPublicKey: owner.pair.signingPublicKey(), sign }, where), proof, one.to);
    };
    const part = await built(exit(400_000_000n));
    const accounts = (part.accounts ?? []).map((account) => account.address);
    expect([part.programAddress, accounts.length, accounts[0], accounts[2], accounts[8]]).toEqual([GHOST, 9, payer, POOL, to]);
    // The seven accounts of an order made of a note, then the pool's own account of lamports, which is the pool's
    // program's and is written to, then the address, which is written to and signs nothing.
    expect((part.accounts ?? []).slice(7).map((account) => account.role)).toEqual([AccountRole.WRITABLE, AccountRole.WRITABLE]);
    expect((part.accounts ?? []).filter((account) => account.role === AccountRole.WRITABLE_SIGNER || account.role === AccountRole.READONLY_SIGNER).map((account) => account.address)).toEqual([payer]);
    const data = Uint8Array.from(part.data ?? []);
    expect([data[0], data[1]]).toEqual([OWN_NOTES_DOOR, 19]);
    // The amount stands once in what is sent, as the ledger writes a number.
    const number = new Uint8Array(8);
    new DataView(number.buffer).setBigUint64(0, 400_000_000n, true);
    let places = 0;
    for (let i = 0; i + 8 <= data.length; i += 1) if (number.every((byte, j) => data[i + j] === byte)) places += 1;
    expect(places).toBe(1);
    // One note is published: the rest. Where the whole note leaves, none is, and the address may be the payer herself.
    const read = readTransact(data.subarray(1), []);
    expect([read?.nullifiers.map(hex), read?.outputs.length]).toEqual([[hex(spent.nullifier())], 1]);
    const whole = await built(exit(1_000_000_000n, { to: payer }));
    expect([(whole.accounts ?? []).length, (whole.accounts ?? [])[8]?.address, readTransact(Uint8Array.from(whole.data ?? []).subarray(1), [])?.outputs.length]).toEqual([9, payer, 0]);
  });
});

describe.skipIf(!RUN)('the orders a run of the engine made of notes, stated again with the pool\'s SDK for JavaScript', () => {
  const made = (): ReturnType<typeof script> => script().filter((line) => line.kind === 'hidden');
  let registry: AssetRegistry;
  let tree: Address;
  let relayer: Address;

  beforeAll(async () => {
    await initializePoseidon();
    const pool = new Uint8Array(getBase58Encoder().encode(POOL));
    registry = new AssetRegistry(startingAccounts().filter((account) => same(account.owner, pool) && account.data.length === 48 && account.data[0] === 5).map((account) => {
      const record = decodeSplAssetRegistry(account.data);
      return [record.assetId, record.mint] as const;
    }));
    relayer = decode.decode(unhex(roles()['relayer']?.solana ?? ''));
    // The tree every order of the run names: the second account of its instruction.
    const first = made()[0];
    tree = decompileMessage(transaction(first?.name ?? '').message).instructions[0]?.accounts?.[1]?.address ?? ('' as Address);
  });

  it('states every one of them as the run stated it, and builds its instruction: the run\'s, byte for byte, with the run\'s own proof in it', async () => {
    const all = leaves();
    const service = keypair(serviceSeed()).pair;
    const count = { orders: 0, buys: 0, sells: 0, withRest: 0, statements: 0, bytes: 0, proved: 0 };
    const prover = ASKS ? new ProverClient({ url: PROVER ?? '', allowInsecureHttp: true }) : undefined;
    for (const line of made()) {
      const name = line.name;
      const maker = keypair(walletSeeds()[line.detail['maker'] ?? ''] ?? new Uint8Array(32));
      const mint = decode.decode(markets()[line.detail['market'] ?? '']?.mint ?? new Uint8Array(32));
      const market = await marketAddress(GHOST, mint, service.shieldedAddress().viewingPublicKey.toBytes());
      const held = all.find((leaf) => leaf.leaf === BigInt(line.detail['input'] ?? '-1'));
      if (!held) throw new Error(`${name}: the run wrote down no such leaf`);
      const asset = held.asset === 'sol' ? SOL_MINT : mint;
      const spent = ProofInputUtxo.fromKeypair(new Utxo({ owner: maker.pair.shieldedAddress().signingPublicKey, asset, mint: Mint.fromRegistry(registry, asset), amount: held.amount, blinding: unhex(held.blinding) as never, ringProgramId: GHOST }), maker.pair);
      // The note that is spent is the leaf the run wrote down, and its nullifier the one the run's instruction publishes.
      const sent = instructionData(name);
      expect([sent[0], sent[1]], name).toEqual([OWN_NOTES_DOOR, 19]);
      const transact = readTransact(sent.subarray(1), []);
      if (!transact) throw new Error(`${name}: the run's instruction is no transact`);
      const end = endOf(sent.subarray(1));
      expect([hex(spent.hash()), hex(spent.nullifier())], name).toEqual([held.hash, hex(transact.nullifiers[0] ?? new Uint8Array())]);
      // Which order of the run it is: the run's test counts its orders, and draws what a wallet would draw from the count.
      const nonce = BigInt(line.detail['nonce'] ?? '0');
      let n = 0n;
      for (let i = 1n; i < 500n && n === 0n; i++) if (Buffer.from(fixtureBytes('order-nonce', i).subarray(24)).readBigUInt64BE() === nonce) n = i;
      expect(n, name).toBeGreaterThan(0n);
      const side = line.detail['side'] === '1' ? 'buy' as const : 'sell' as const;
      const order: NoteOrder = {
        program: GHOST, payer: relayer, spent, maker: maker.pair.shieldedAddress(), market,
        terms: { side, limit: BigInt(line.detail['limit'] ?? '0'), lastSlot: BigInt(line.detail['expiry'] ?? '0'), nonce, pay: maker.pair.shieldedAddress() },
        amount: BigInt(line.detail['amount'] ?? '0'), seed: fixtureBytes('transaction-seed', n), tags: [fixtureBytes('hidden-order-tag', 2n * n), fixtureBytes('hidden-order-tag', 2n * n + 1n)], expiryUnixTs: 1_900_000_000n,
      };
      // The notes it makes are the notes the run's instruction publishes: their commitments, and the tags they are published with.
      const outputs = noteOrderOutputs(order);
      expect(outputs.made.map((note, i) => [hex(note.hash(0)), hex(order.tags[i] ?? new Uint8Array())]), name).toEqual(transact.outputs.map((output) => [hex(output.hash), hex(output.tag)]));
      expect(outputs.made.map((note) => hex(note.hash(0))), name).toEqual(all.filter((leaf) => leaf.transaction === name).map((leaf) => leaf.hash));
      // What is encrypted cannot be made twice: a salt is drawn. So the statement is made with what the run published.
      const sealed = { key: X25519PublicKey.fromBytes(transact.viewingKey as never), salt: transact.salt, bodies: transact.outputs.map((output) => output.data ?? new Uint8Array()) };
      expect(hex(maker.pair.transactionViewingKey(spent.nullifier()).publicKey().toBytes()), name).toBe(hex(transact.viewingKey));
      const inputs = noteOrderInputs(order, outputs, sealed);
      expect(hex(inputs.privateTxHash()), name).toBe(hex(end.privateTxHash));
      // Where the note is in the tree: the tree as it was before the order, which is every leaf before the order's own.
      const firstMade = all.find((leaf) => leaf.transaction === name)?.leaf ?? 0n;
      const before = all.filter((leaf) => leaf.leaf < firstMade).map((leaf) => unhex(leaf.hash));
      const after = decodeTreeHeadRoots(accountAfter(name, 'tree'));
      expect(hex(after.nullifierRoot), name).toBe(hex(emptyNullifierRoot()));
      const proof = spendProof(tree, before, { hash: spent.hash(), nullifier: spent.nullifier(), leaf: held.leaf }, end.rootIndex, after.nullifierRoot);
      // The root that is shown against is one the pool's tree account kept: the root before the order, one place before the newest.
      expect(Buffer.from(accountAfter(name, 'tree')).includes(Buffer.from(stateProof(before, Number(held.leaf)).root)), name).toBe(true);
      expect(end.rootIndex + 1, name).toBe(after.stateRootIndex);
      const assembled = await assembleNoteOrder(inputs, GHOST, { signingPublicKey: maker.pair.signingPublicKey(), sign: async (message) => maker.key.sign(message) }, proof);
      expect([hex(assembled.privateTxHash), assembled.nullifiers.map(hex)], name).toEqual([hex(end.privateTxHash), [hex(spent.nullifier())]]);
      // The instruction, with the run's own proof put in where the proof goes: the bytes the run sent, and the run's accounts.
      const marked = await noteOrderInstruction(GHOST, relayer, assembled, { a: filled(32, 0xa1), b: filled(128, 0xb2), c: filled(32, 0xc3), commitment: filled(32, 0xd4), commitmentPok: filled(32, 0xe5) } as never);
      const at = (byte: number, length: number): number => Buffer.from(marked.data ?? new Uint8Array()).indexOf(Buffer.from(filled(length, byte)));
      const places = { a: at(0xa1, 32), b: at(0xb2, 128), c: at(0xc3, 32), commitment: at(0xd4, 32), commitmentPok: at(0xe5, 32) };
      expect(Object.values(places).every((place) => place > 0), name).toBe(true);
      expect(places.a, name).toBe(1 + end.proofAt);
      const of = (place: number, length: number): Uint8Array => sent.subarray(place, place + length);
      const built = await noteOrderInstruction(GHOST, relayer, assembled, { a: of(places.a, 32), b: of(places.b, 128), c: of(places.c, 32), commitment: of(places.commitment, 32), commitmentPok: of(places.commitmentPok, 32) } as never);
      expect(Buffer.from(built.data ?? new Uint8Array()).toString('hex'), name).toBe(hex(sent));
      const ran = decompileMessage(transaction(name).message).instructions[0];
      expect([built.programAddress, built.accounts], name).toEqual([ran?.programAddress, ran?.accounts]);
      // The public statement. A pool that takes a stand-in for a proof takes the hash of the statement in its place,
      // and nothing after it: where the rest of the proof is all zeros, its first part has to be the statement made here.
      if ([...of(places.b, 128), ...of(places.c, 32)].every((byte) => byte === 0)) {
        expect(hex(of(places.a, 32)), `${name}: the statement`).toBe(hex(assembled.publicInputHash));
        count.statements += 1;
      }
      // Where a prover is named, it is asked for a proof of this statement as a wallet would ask: through the maker's
      // own key holder, which puts her nullifier secret in. The instruction that carries what it answers is the
      // run's but for the proof: as long, and the same wherever no part of a proof is.
      if (prover) {
        const answer = await LocalKeys.fromKeypair(maker.pair, prover).prove(assembled.proverInputs).catch((error: unknown) => {
          const e = (error ?? {}) as { code?: unknown; message?: unknown; details?: unknown };
          throw new Error(`${name}: the pool's prover at ${PROVER} gave no proof: ${[e.code, e.message, e.details === undefined ? undefined : JSON.stringify(e.details)].filter((part) => part !== undefined).join(' | ')}`);
        });
        const carried = await noteOrderInstruction(GHOST, relayer, assembled, compressProof(answer) as never);
        const but = Uint8Array.from(carried.data ?? []);
        expect(but.length, `${name}: with the prover's proof`).toBe(sent.length);
        for (const [place, length] of [[places.a, 32], [places.b, 128], [places.c, 32], [places.commitment, 32], [places.commitmentPok, 32]] as const) but.set(sent.subarray(place, place + length), place);
        expect(Buffer.from(but).toString('hex'), `${name}: with the prover's proof`).toBe(hex(sent));
        count.proved += 1;
      }
      count.orders += 1;
      count.bytes += sent.length;
      if (side === 'buy') count.buys += 1;
      else count.sells += 1;
      if (outputs.made.length === 2) count.withRest += 1;
    }
    expect([count.orders, count.buys, count.sells]).toEqual([8, 5, 3]);
    // Either every proof of the run is a stand-in, and each begins with the statement made here, or none is one.
    expect([0, count.orders]).toContain(count.statements);
    expect(count.proved).toBe(prover ? count.orders : 0);
    console.log(`spend: ${count.orders} orders of the run that were made of a note (${count.buys} purchases, ${count.sells} sales, ${count.withRest} that gave a rest back) stated here with the pool's SDK for JavaScript: the note spent, the notes made, the tags and the hash of the private transaction are the run's, and so are the accounts and all ${count.bytes} bytes of the instructions with the run's own proofs in them; ${count.statements === 0 ? 'the run\'s proofs are real, so no public statement stands in them to compare' : `the public statement of all ${count.statements} is the one the run's stand-in proofs begin with`}; ${prover ? `the pool's prover at ${PROVER} made a proof of each of the ${count.proved} when it was asked from here, through its maker's own key holder` : 'no prover was asked for a proof of them'}`);
  }, 900_000);
});
V62B_FILE_34
mkdir -p "$C/repo/shared/src/ghost-engine"
cat > "$C/repo/shared/src/ghost-engine/fate.ts" <<'V62B_FILE_35'
/**
 * What became of an order: filled, paid back, or neither yet.
 *
 * The service pays an order in a transaction of the market: a fill, through
 * the engine's market door, or a refund, through its refund door. It
 * publishes each note it pays with a tag that is made of the order: of its
 * terms, of the shielded address it pays, and of the commitment of the
 * order's note. Whoever made the order can make those tags again, and nobody
 * else can before the service publishes them: neither the terms nor the
 * address are public. So a maker finds the transaction that paid her order
 * among the market's transactions without opening anything, and without
 * asking the service.
 *
 * A tag says that an order was paid and in which transaction. It does not
 * say what the note holds: that is read with the wallet's viewing key
 * (`notes.ts`).
 */
import type { Address } from '@solana/kit';
import { type LedgerTransaction, paidBack, shieldedTransactions } from './notes.js';
import { type OrderTerms, termsBytes } from './order.js';

const text = (words: string): Uint8Array => new TextEncoder().encode(words);
/** What every hash of the service begins with, and what this one is of. */
const DOMAIN = text('GHOST V50A');
const LABEL = text('result tag');

/** A fill pays an order two notes at most: what it bought, and change. The fill of a sale pays one, and so does a refund. */
export const RESULT_NOTES = 2;

/** The engine's doors a market's state moves through: with a stage, and with its payload. A fill goes through one of them. */
const MARKET_DOOR: readonly number[] = [8, 24];

/** What a maker keeps of an order to learn what became of it. */
export interface KeptTerms {
  /** The order's terms, with the shielded address it pays. */
  readonly terms: OrderTerms;
  /** The commitment of the order's note: what the pool appended to its tree for the order. */
  readonly note: Uint8Array;
}

/**
 * The tag of the `j`-th note that a fill or a refund of an order pays: 31
 * bytes of SHA-256 over the service's label, the 25 bytes of the terms, the
 * 99 bytes of the address and the commitment of the order's note, after a
 * zero byte.
 */
export async function resultTag(order: KeptTerms, j: number): Promise<Uint8Array> {
  if (order.note.length !== 32) throw new RangeError('the commitment of a note is 32 bytes');
  if (!Number.isInteger(j) || j < 0 || j >= RESULT_NOTES) throw new RangeError('an order is paid a first note, and at most a second');
  const parts = [DOMAIN, LABEL, termsBytes(order.terms), order.terms.pay.toBytes(), order.note, Uint8Array.of(j)];
  const all = new Uint8Array(parts.reduce((length, part) => length + part.length, 0));
  let at = 0;
  for (const part of parts) {
    all.set(part, at);
    at += part.length;
  }
  const tag = new Uint8Array(await crypto.subtle.digest('SHA-256', all));
  tag[0] = 0;
  return tag;
}

/** What became of an order, as far as the transactions that were read go. */
export type Fate =
  | {
      /** The service filled it, or it was paid back: by the service when its last slot had passed, or by its maker. */
      readonly state: 'filled' | 'paid_back';
      /** The transaction that paid it, and the slot it landed in. */
      readonly signature: string;
      readonly slot: bigint;
      /** Where in the pool's tree the notes are that it was paid: one, or two where a purchase got change. */
      readonly leaves: readonly bigint[];
    }
  | {
      /** Nothing that was read paid it. `waiting`: it can still be filled. `lapsed`: its last slot has passed, and it waits to be paid back. */
      readonly state: 'waiting' | 'lapsed';
    };

const hex = (bytes: Uint8Array): string => Array.from(bytes, (byte) => byte.toString(16).padStart(2, '0')).join('');

/**
 * What became of each order, from transactions of its market, the oldest
 * first. A transaction counts only where it went through the market door or
 * the refund door of `engine` and did not fail, and an output only where the
 * pool itself recorded it for a transact of that ring: anybody can publish a
 * tag once it is public, in a transaction of their own, and none of that is
 * a payment. Of the transactions that count, the oldest one that carries a
 * tag of the order is the one that paid it.
 *
 * `now` is the slot the ledger is at: an order nothing paid is waiting while
 * its last slot has not passed.
 */
export async function fatesOf(orders: readonly KeptTerms[], transactions: readonly LedgerTransaction[], engine: Address, pool: Address, now: bigint): Promise<Fate[]> {
  // Every tag the engine's two doors published, with where and how: the first time it was published.
  const published = new Map<string, { readonly signature: string; readonly slot: bigint; readonly leaf: bigint; readonly back: boolean }>();
  for (const transaction of transactions) {
    if (transaction.failed) continue;
    const back = paidBack(transaction, engine);
    const filled = transaction.groups.some((group) => group.outer.program === engine && MARKET_DOOR.includes(group.outer.data[0] ?? -1));
    if (!back && !filled) continue;
    for (const transact of shieldedTransactions(transaction, pool)) {
      if (transact.ringProgramId !== engine) continue;
      for (const output of transact.outputSlots) {
        const tag = hex(output.viewTag);
        if (!published.has(tag)) published.set(tag, { signature: transaction.signature, slot: transaction.slot, leaf: output.outputContext.leafIndex, back });
      }
    }
  }
  const fates: Fate[] = [];
  for (const order of orders) {
    const hits = [];
    for (let j = 0; j < RESULT_NOTES; j++) {
      const hit = published.get(hex(await resultTag(order, j)));
      if (hit) hits.push(hit);
    }
    const first = hits[0];
    if (first === undefined) {
      fates.push({ state: now > order.terms.lastSlot ? 'lapsed' : 'waiting' });
      continue;
    }
    // The notes of one payment are of one transaction: a tag found elsewhere is somebody's copy, and no part of it.
    const leaves = hits.filter((hit) => hit.signature === first.signature).map((hit) => hit.leaf);
    fates.push({ state: first.back ? 'paid_back' : 'filled', signature: first.signature, slot: first.slot, leaves });
  }
  return fates;
}
V62B_FILE_35
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-exits.ts" <<'V62B_FILE_36'
/**
 * The two ways a token could leave the GHOST engine's ring, as a wallet that
 * does not use this site could take them with the pool's SDK alone.
 *
 * Nothing in this repository makes these transactions for anybody: the site
 * offers neither. They are built here for the tests that hold the engine to
 * what was decided for it: the tokens of a launch stay in the pool.
 *
 *   - In the open. A transaction of a wallet's own note that names a public
 *     transfer of the token: the pool pays that many out of its own account
 *     for the token into an ordinary token account. This is how lamports
 *     leave (`noteExitInputs` in `shared/src/ghost-engine/spend.ts`), with a
 *     token in the place of SOL.
 *   - Without anything in the open. A transaction one of whose outputs names
 *     no ring. The pool calls that its default ring: a note of it is spent by
 *     its owner alone, with no signature of the engine's program, and the
 *     pool pays it out to wherever its owner says. The pool's SDK builds such
 *     an output when it is told no ring for it, publishes its owner, and
 *     writes its bytes under the scheme of the pool's own ring.
 *
 * Both go through the engine's door for a wallet's own notes, its instruction
 * 3, and through no other. Up to revision 6 the engine's program handed both
 * to the pool as they were. Since revision 7 it refuses the first with its
 * error 7405 and the second with its error 7406, by what the instruction
 * says and before the pool is asked.
 *
 * The proof each carries is asked for as a wallet asks for the proof of a
 * sale. Where the prover gives none, the instruction is built all the same,
 * with zeros where the proof goes, and `proved` says so: the engine's
 * program reads no proof, so what it says of the instruction is the same.
 *
 * `atTheDoor` reads an instruction as the engine's program of revision 7
 * does, and says which of the two errors it gets, or neither.
 */
import { getSplAssetVaultAddress, getTreeAddress } from '@heliuslabs/spr/addresses';
import { InstructionTag, TransactWithdrawal, encodeTransactInstructionData, ringTransactAccounts } from '@heliuslabs/spr/interface';
import { ringAuthAddress } from '@heliuslabs/spr/internal';
import type { ShieldedAddress } from '@heliuslabs/spr/keypair';
import { AssetRegistry, Mint, type ProofOutputUtxo, SppProofInputs, createExternalData, createProofOutput, encryptConfidentialTransfer, outputBlindingSeed, transactOutputBlinding } from '@heliuslabs/spr/transaction';
import { type AccountMeta, type Address, type Instruction, address, getAddressEncoder, getProgramDerivedAddress } from '@solana/kit';
import { createAssociatedTokenAccountIdempotentInstruction, getAssociatedTokenAddressSync } from '@solana/spl-token';
import { PublicKey } from '@solana/web3.js';
import { drawElement, drawViewTag } from '../shared/src/ghost-engine/draw.js';
import type { EngineWallet } from '../shared/src/ghost-engine/flows.js';
import { TOKEN_PROGRAM } from '../shared/src/ghost-engine/instructions.js';
import { POOL } from '../shared/src/ghost-engine/mint.js';
import { type PaidNote, withViewingKey } from '../shared/src/ghost-engine/notes.js';
import { type NoteProofs, OWN_NOTES_DOOR, POOL_TREE, assembleNoteOrder } from '../shared/src/ghost-engine/spend.js';
import { fromLegacyInstructions } from '../shared/src/tx.js';

/** The engine's error for a transaction of a wallet's own notes that names a public transfer of a token. */
export const TOKEN_IN_THE_OPEN = 7405;
/** The engine's error for a transaction of a wallet's own notes one of whose outputs the pool would take for a note of its default ring. */
export const NOTE_OF_THE_DEFAULT_RING = 7406;
/** A custom error of a program as a node writes it in a program's log. */
export const asTheNodeWritesIt = (code: number): string => `custom program error: 0x${code.toString(16)}`;

/** The pool's own name for no token: what an empty place of a transaction holds. */
const NOTHING = '11111111111111111111111111111111' as Address;

/** What the engine's program of revision 7 reads of an instruction for its door for a wallet's own notes. */
export interface AtTheDoor {
  /** What the instruction moves in the open: SOL or a token, into the pool or out of it, and how much. */
  readonly inTheOpen: readonly { readonly token: boolean; readonly deposit: boolean; readonly amount: bigint }[];
  /** Of each output, whether the pool would take its bytes for a note of its default ring: the scheme it is written under, where its bytes say one. */
  readonly outputs: readonly { readonly scheme: number | null; readonly ofTheDefaultRing: boolean }[];
  /** The error the program fails the instruction with, or `null`: then it hands it to the pool. */
  readonly refusedWith: number | null;
}

/**
 * Reads an instruction for the engine's door for a wallet's own notes as the engine's program of revision 7
 * does: the public transfers it names, and of each output whether its bytes are those of a note of the pool's
 * default ring: a first byte of 1, the length of what follows in the next four, and the scheme byte 3. `null`
 * where the bytes are not such an instruction as far as the program reads them.
 */
export function atTheDoor(data: Uint8Array): AtTheDoor | null {
  if (data[0] !== OWN_NOTES_DOOR || data[1] !== InstructionTag.ringTransact) return null;
  const view = new DataView(data.buffer, data.byteOffset, data.byteLength);
  let at = 2 + 8 + 33 + 16;
  const take = (n: number): number => {
    if (at + n > data.length) throw new RangeError('the instruction ends before what the program reads of it');
    at += n;
    return at - n;
  };
  try {
    const inTheOpen: { token: boolean; deposit: boolean; amount: bigint }[] = [];
    for (let legs = data[take(1)] ?? 0; legs > 0; legs -= 1) {
      const kind = data[take(1)] ?? 255;
      if (kind > 3) return null;
      inTheOpen.push({ token: kind >= 2, deposit: kind % 2 === 0, amount: view.getBigUint64(take(8), true) });
      if (kind >= 2) take(1);
    }
    for (let i = 0; i < 2; i += 1) {
      const flag = data[take(1)] ?? 255;
      if (flag > 1) return null;
      take(32 * flag);
    }
    const outputs: { scheme: number | null; ofTheDefaultRing: boolean }[] = [];
    for (let count = data[take(1)] ?? 0; count > 0; count -= 1) {
      take(32);
      const how = data[take(1)] ?? 255;
      if (how > 1) return null;
      take(how === 0 ? 32 : 1);
      const flag = data[take(1)] ?? 255;
      if (flag > 1) return null;
      if (flag === 0) {
        outputs.push({ scheme: null, ofTheDefaultRing: false });
        continue;
      }
      const size = view.getUint16(take(2), true);
      const body = data.subarray(take(size), at);
      const framed = body.length >= 6 && body[0] === 1 && new DataView(body.buffer, body.byteOffset, body.byteLength).getUint32(1, true) === body.length - 5;
      outputs.push({ scheme: body.length >= 6 ? (body[5] ?? null) : null, ofTheDefaultRing: framed && body[5] === 3 });
    }
    const refusedWith = inTheOpen.some((leg) => leg.token) ? TOKEN_IN_THE_OPEN : outputs.some((output) => output.ofTheDefaultRing) ? NOTE_OF_THE_DEFAULT_RING : null;
    return { inTheOpen, outputs, refusedWith };
  } catch (error) {
    if (error instanceof RangeError) return null;
    throw error;
  }
}

/** What a wallet that takes a way out brings. */
export interface WayOutMeans {
  /** Whose note it is. It has to hold keys of the pool, sign a message, and have a proof made. */
  readonly wallet: EngineWallet;
  /** The engine's program: the ring the note is in. */
  readonly program: Address;
  /** A note of a token in the engine's ring, unspent. */
  readonly note: PaidNote;
  /** The pool's number for the note's token. */
  readonly number: bigint | undefined;
  /** How much of the note is to leave. Less than all of it: the rest stays a note of the engine's ring. */
  readonly amount: bigint;
  /** Where the note is in the pool's tree. */
  readonly proofs: NoteProofs;
}

/** A way out, built: what to hand a node. */
export interface WayOut {
  /** Everything of the transaction: the instruction for the engine's door, after what it needs beside it. */
  readonly instructions: readonly Instruction[];
  /** The instruction for the engine's door. */
  readonly door: Instruction;
  /** Whether the pool's prover made the proof the instruction carries. */
  readonly proved: boolean;
  /** What was said where no proof was made. */
  readonly said: string;
}

interface Stated {
  readonly inputs: SppProofInputs;
  readonly withdrawal?: Parameters<typeof TransactWithdrawal.spl>[0];
}

function rest(means: WayOutMeans): { readonly first: Uint8Array; readonly seedBytes: Uint8Array; readonly mint: Mint; readonly blinding: (place: number) => ReturnType<typeof transactOutputBlinding> } {
  const held = means.note.input.utxo;
  if (means.note.ring !== means.program || means.note.spent) throw new RangeError('a way out starts from an unspent note of the engine\'s ring');
  if (means.amount <= 0n || means.amount >= held.amount) throw new RangeError('some of the note leaves, and some of it stays');
  const first = means.note.input.nullifier();
  const seedBytes = drawElement();
  const seed = outputBlindingSeed(first, seedBytes as never);
  const mint = held.mint ?? Mint.fromRegistry(new AssetRegistry(means.number === undefined ? [] : [[means.number, held.asset]]), held.asset);
  return { first, seedBytes, mint, blinding: (place) => transactOutputBlinding(first, seed, place) };
}

async function sealed(means: WayOutMeans, first: Uint8Array, made: readonly ProofOutputUtxo[]): Promise<ReturnType<typeof encryptConfidentialTransfer>> {
  if (!means.wallet.keys) throw new RangeError('a wallet without keys of the pool spends no note');
  const [tx] = await means.wallet.keys.transactionKeys([{ viewingPublicKey: means.wallet.shielded.viewingPublicKey, firstNullifier: first as never }]);
  if (!tx) throw new Error('the wallet gave no key for the transaction');
  try {
    return encryptConfidentialTransfer(tx, { outputs: made });
  } finally {
    tx.destroy();
  }
}

async function carried(means: WayOutMeans, stated: Stated): Promise<{ readonly door: Instruction; readonly proved: boolean; readonly said: string }> {
  const { wallet, program, note } = means;
  if (!wallet.signMessage || !wallet.prove) throw new RangeError('a wallet that cannot sign a message or have a proof made spends no note');
  const where = await means.proofs({ hash: note.input.hash(), nullifier: note.input.nullifier(), leaf: note.leaf });
  const assembled = await assembleNoteOrder(stated.inputs, program, { signingPublicKey: wallet.shielded.signingPublicKey, sign: wallet.signMessage.bind(wallet) }, where);
  let proved = true;
  let said = '';
  // Zeros where the proof goes, where the prover gave none: in the places and sizes a proof of this rail has.
  let proof: Parameters<typeof assembled.withProof>[0] = { a: new Uint8Array(32), b: new Uint8Array(128), c: new Uint8Array(32), commitment: new Uint8Array(32), commitmentPok: new Uint8Array(32) } as never;
  try {
    proof = await wallet.prove(assembled);
  } catch (error) {
    proved = false;
    said = error instanceof Error ? error.message : String(error);
  }
  const data = assembled.withProof(proof);
  const tree = getTreeAddress(POOL_TREE);
  const listed = await ringTransactAccounts({
    payer: { address: wallet.address } as never,
    inputTrees: [tree],
    outputTree: tree,
    ringAuth: await ringAuthAddress(program),
    inputs: data.inputs,
    treeContexts: data.treeContexts,
    ...(stated.withdrawal === undefined ? {} : { withdrawal: TransactWithdrawal.spl(stated.withdrawal) }),
  });
  const accounts: AccountMeta[] = listed.map((a) => ({ address: a.address, role: a.role }));
  return { door: { programAddress: program, accounts, data: Uint8Array.of(OWN_NOTES_DOOR, InstructionTag.ringTransact, ...encodeTransactInstructionData(data)) }, proved, said };
}

/** The token account a wallet's address has for a token by convention: where a token that left in the open would be. */
export function ownTokenAccount(wallet: Address, mint: Address): Address {
  return address(getAssociatedTokenAddressSync(new PublicKey(mint), new PublicKey(wallet), false, new PublicKey(TOKEN_PROGRAM)).toBase58());
}

/** The pool's account for a token: every unit of it that is in a note of the pool is there. */
export async function poolTokenAccount(mint: Address): Promise<Address> {
  return getSplAssetVaultAddress(mint);
}

/**
 * The first way: `amount` of the note's token is to be paid, in the open, from the pool's account for the token
 * to the wallet's own token account, which the transaction makes first if it is not there. The rest of the note
 * stays the wallet's, as a note of the engine's ring.
 */
export async function tokenInTheOpen(means: WayOutMeans): Promise<WayOut> {
  const { wallet, program, note } = means;
  const held = note.input.utxo;
  const { first, seedBytes, mint, blinding } = rest(means);
  const stays = createProofOutput({ asset: held.asset, mint, ringProgramId: program, ownerAddress: wallet.shielded, amount: held.amount - means.amount, blinding: blinding(0) });
  const nothing = createProofOutput({ asset: NOTHING, amount: 0n, blinding: blinding(1), ringProgramId: program, compact: true });
  const encrypted = await sealed(means, first, [stays]);
  const body = encrypted.payload[0]?.data;
  if (!body) throw new Error('the pool\'s SDK left a note without its bytes');
  const [vault, bump] = await getProgramDerivedAddress({ programAddress: POOL, seeds: ['spl_asset_vault', getAddressEncoder().encode(held.asset)] });
  const to = ownTokenAccount(wallet.address, held.asset);
  const tag = drawViewTag();
  const externalData = createExternalData({
    instructionDiscriminator: InstructionTag.ringTransact,
    expiryUnixTs: BigInt(Math.floor(Date.now() / 1000) + 600),
    txViewingPublicKey: encrypted.txViewingPublicKey,
    salt: encrypted.salt as never,
    interfaceTransfers: [{ kind: 'spl', mint: held.asset as never, isDeposit: false, amount: means.amount, tokenAccount: to as never, splInterfaceBump: bump }],
    outputs: [{ utxoHash: stays.hash(POOL_TREE), ownerTag: { kind: 'inline' as const, value: tag as never }, data: withViewingKey(body, encrypted.txViewingPublicKey) }],
    resolvedOwnerTags: [tag] as never,
    messages: [],
  });
  const inputs = new SppProofInputs({ payer: wallet.address, inputUtxos: [note.input], outputs: [stays, nothing], externalData, blindingSeed: seedBytes as never, outputTreeId: POOL_TREE });
  const made = await carried(means, { inputs, withdrawal: { mint: held.asset as never, splTokenInterface: vault as never, recipientTokenAccount: to as never, tokenProgram: TOKEN_PROGRAM as never } });
  const owner = new PublicKey(wallet.address);
  const account = fromLegacyInstructions([createAssociatedTokenAccountIdempotentInstruction(owner, new PublicKey(to), owner, new PublicKey(held.asset), new PublicKey(TOKEN_PROGRAM))]);
  return { instructions: [...account, made.door], ...made };
}

/**
 * The second way: `amount` of the note's token becomes a note that names no ring, owned by `to`, and nothing
 * moves in the open. The rest of the note stays the wallet's, as a note of the engine's ring. `to` is another
 * wallet's address: on the rail that hides who spends, the pool's SDK publishes no owner that is the spender.
 */
export async function noteOfTheDefaultRing(means: WayOutMeans, to: ShieldedAddress): Promise<WayOut> {
  const { wallet, program, note } = means;
  const held = note.input.utxo;
  const { first, seedBytes, mint, blinding } = rest(means);
  const leaves = createProofOutput({ asset: held.asset, mint, ownerAddress: to, amount: means.amount, blinding: blinding(0) });
  const stays = createProofOutput({ asset: held.asset, mint, ringProgramId: program, ownerAddress: wallet.shielded, amount: held.amount - means.amount, blinding: blinding(1) });
  const encrypted = await sealed(means, first, [leaves, stays]);
  const [away, kept] = encrypted.payload;
  if (!away || !kept) throw new Error('the pool\'s SDK left a note without its bytes');
  const tag = drawViewTag();
  const externalData = createExternalData({
    instructionDiscriminator: InstructionTag.ringTransact,
    expiryUnixTs: BigInt(Math.floor(Date.now() / 1000) + 600),
    txViewingPublicKey: encrypted.txViewingPublicKey,
    salt: encrypted.salt as never,
    interfaceTransfers: [],
    // The output that names no ring is published with its owner's tag, as the pool's SDK has it, and with its
    // bytes as the SDK wrote them. The output that stays is published as every note of this ring is.
    outputs: [
      { utxoHash: leaves.hash(POOL_TREE), ownerTag: { kind: 'inline' as const, value: away.viewTag as never }, data: away.data },
      { utxoHash: stays.hash(POOL_TREE), ownerTag: { kind: 'inline' as const, value: tag as never }, data: withViewingKey(kept.data, encrypted.txViewingPublicKey) },
    ],
    resolvedOwnerTags: [away.viewTag, tag] as never,
    messages: [],
  });
  const inputs = new SppProofInputs({ payer: wallet.address, inputUtxos: [note.input], outputs: [leaves, stays], externalData, blindingSeed: seedBytes as never, outputTreeId: POOL_TREE });
  const made = await carried(means, { inputs });
  return { instructions: [made.door], ...made };
}
V62B_FILE_36
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-exits.test.ts" <<'V62B_FILE_37'
/**
 * The two ways a token could leave the engine's ring, on paper: this
 * repository's reading of an instruction for the engine's door for a
 * wallet's own notes (`atTheDoor` in `tests/ghost-engine-exits.ts`), held
 * against a run of the engine.
 *
 * The run of the engine gate V62A sent eight changed copies of two of its
 * orders through that door, each before its order: three with a public
 * transfer of a token, three with an output marked as a note of the pool's
 * default ring, one with a public transfer of a lamport, and one whose
 * output only looks marked. The program of revision 7 refused the first six
 * and handed the last two to the pool. Read here, from the bytes the run
 * kept, each copy gets what the run says it got; and none of the orders the
 * run made of notes is one the program refuses.
 */
import { describe, expect, it } from 'vitest';
import { NOTE_OF_THE_DEFAULT_RING, TOKEN_IN_THE_OPEN, atTheDoor } from './ghost-engine-exits.js';
import { NO_RUN, RUN, instructionData, refusals, refusedInstructionData, script } from './ghost-engine-run.js';

/** The error of the pool for a proof that does not prove what the transaction says. */
const NOT_PROVED = 7008;

describe.skipIf(!RUN)('the door for a wallet\'s own notes, against a run of the engine', () => {
  it('reads each of the eight changed copies of the run as the engine\'s program did: six it refused, for a token in the open or for a note of the pool\'s default ring, and two it handed to the pool', () => {
    const changed = script().filter((line) => line.kind === 'changed');
    expect(changed.map((line) => [line.detail['of'], line.detail['what']])).toEqual([
      ['t300_pool_sell_bob', 'tokens_out'], ['t300_pool_sell_bob', 'tokens_in'], ['t300_pool_sell_bob', 'lamports_and_tokens_out'], ['t300_pool_sell_bob', 'marked'], ['t300_pool_sell_bob', 'lamports_out'], ['t300_pool_sell_bob', 'no_mark'],
      ['t300_pool_buy_carol', 'first_marked'], ['t300_pool_buy_carol', 'second_marked'],
    ]);
    const failed = refusals();
    const read = changed.map((line) => {
      const door = atTheDoor(refusedInstructionData(line.name));
      if (!door) throw new Error(`${line.name}: not an instruction for the door of a wallet's own notes`);
      // What the run says came of it: it failed on the ledger, with the error of the engine's program or with the pool's.
      const ended = failed.filter((one) => one.name === line.name);
      expect([line.said, ended.length, ended[0]?.signer], line.name).toEqual(['refused', 1, 'relayer']);
      return { name: line.name, what: line.detail['what'], door, ended: Number(/^Err\(Custom\((\d+)\)\)$/.exec(ended[0]?.error ?? '')?.[1] ?? -1) };
    });
    // What the program refuses, it refuses with its own error; what it hands on, the pool failed: the proof a copy carries is its order's.
    for (const one of read) expect(one.ended, one.name).toBe(one.door.refusedWith ?? NOT_PROVED);
    expect(read.map((one) => one.door.refusedWith)).toEqual([TOKEN_IN_THE_OPEN, TOKEN_IN_THE_OPEN, TOKEN_IN_THE_OPEN, NOTE_OF_THE_DEFAULT_RING, null, null, NOTE_OF_THE_DEFAULT_RING, NOTE_OF_THE_DEFAULT_RING]);
    // What was changed in each, read from its bytes.
    const by = Object.fromEntries(read.map((one) => [one.what, one.door]));
    expect(by['tokens_out']?.inTheOpen).toEqual([{ token: true, deposit: false, amount: 1n }]);
    expect(by['tokens_in']?.inTheOpen).toEqual([{ token: true, deposit: true, amount: 1n }]);
    expect(by['lamports_and_tokens_out']?.inTheOpen).toEqual([{ token: false, deposit: false, amount: 1n }, { token: true, deposit: false, amount: 1n }]);
    expect(by['lamports_out']?.inTheOpen).toEqual([{ token: false, deposit: false, amount: 1n }]);
    expect(by['marked']?.outputs).toEqual([{ scheme: 3, ofTheDefaultRing: true }]);
    expect(by['first_marked']?.outputs).toEqual([{ scheme: 3, ofTheDefaultRing: true }, { scheme: 4, ofTheDefaultRing: false }]);
    expect(by['second_marked']?.outputs).toEqual([{ scheme: 4, ofTheDefaultRing: false }, { scheme: 3, ofTheDefaultRing: true }]);
    // The scheme byte of the pool's own ring under a length that does not fit is no mark: the pool does not take it for one.
    expect(by['no_mark']?.outputs).toEqual([{ scheme: 3, ofTheDefaultRing: false }]);
    console.log(`exits: ${read.length} changed copies of the run read here as the engine's program of revision 7 reads them: ${read.filter((one) => one.door.refusedWith === TOKEN_IN_THE_OPEN).length} name a public transfer of a token (${TOKEN_IN_THE_OPEN}), ${read.filter((one) => one.door.refusedWith === NOTE_OF_THE_DEFAULT_RING).length} have an output written as a note of the pool's default ring (${NOTE_OF_THE_DEFAULT_RING}), and ${read.filter((one) => one.door.refusedWith === null).length} have neither and went on to the pool, which failed them (${NOT_PROVED}): each ended in the run as it is read here`);
  });

  it('finds nothing the program refuses in the eight orders the run made of notes: no public transfer of a token, and every output under the scheme of a ring', () => {
    const made = script().filter((line) => line.kind === 'hidden');
    expect(made.length).toBe(8);
    for (const line of made) {
      const door = atTheDoor(instructionData(line.name));
      expect(door?.refusedWith, line.name).toBeNull();
      expect(door?.inTheOpen, line.name).toEqual([]);
      expect(door?.outputs.every((output) => output.scheme === 4 && !output.ofTheDefaultRing), line.name).toBe(true);
    }
  });

  it('reads nothing where the bytes are not such an instruction: another door, another instruction of the pool, or bytes that end too soon', () => {
    const order = instructionData(script().find((line) => line.kind === 'hidden')?.name ?? '');
    expect(atTheDoor(order)).not.toBeNull();
    expect(atTheDoor(Uint8Array.of(2, ...order.subarray(1)))).toBeNull();
    expect(atTheDoor(Uint8Array.of(3, 18, ...order.subarray(2)))).toBeNull();
    expect(atTheDoor(order.subarray(0, 70))).toBeNull();
    expect(atTheDoor(new Uint8Array(0))).toBeNull();
  });
});

if (!RUN) describe('the door for a wallet\'s own notes, against a run of the engine', () => {
  it.skip(NO_RUN, () => {});
});
V62B_FILE_37
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-before.test.ts" <<'V62B_FILE_38'
/**
 * What the engine let through before its revision 7: a token leaving its
 * ring, in the two ways the pool has for it, on a ledger.
 *
 * The engine's program of revision 6 handed every transaction of a wallet's
 * own notes to the pool as it was. Revision 7 refuses two kinds of them
 * (`tests/ghost-engine-exits.ts` says which, and builds them). This file
 * runs the two on a ledger that is the one of
 * `tests/ghost-engine-launch.test.ts` but for its engine: the program of
 * revision 6 stands where the run's stands. A token is launched from
 * nothing, a wallet buys, the service fills, and then the buyer
 *
 *   - pays half of what she bought to her own token account, in the open;
 *   - makes half of the rest a note of the pool's default ring, for another
 *     wallet, with nothing in the open.
 *
 * Each is stated and signed as a wallet would with the pool's SDK alone, and
 * its proof is asked for where `GHOST_ENGINE_PROVER` says the pool's prover
 * is. What comes of each is one of two things, and the file says which:
 *
 *   - it landed: the pool took it, and the token is where the way leads:
 *     in an ordinary token account, or in a note that the other wallet
 *     reads and that names no ring;
 *   - the prover made no proof of it: then nothing was sent, and what the
 *     prover said is kept. That the pool's circuits take such a transaction
 *     is then not shown here.
 *
 * Anything else fails the file: a proof that was made and a transaction
 * that the node or the ledger then did not take.
 *
 * It runs only where `GHOST_ENGINE_RUN` names the run,
 * `GHOST_ENGINE_BEFORE_LEDGER` a validator started anew from it with the
 * engine's program of revision 6 and a pool that lets anybody add a token,
 * `GHOST_ENGINE_SERVICE` the service's program, `GHOST_ENGINE_RELATION` and
 * `GHOST_ENGINE_REFUND` copies of the run's two relations,
 * `GHOST_ENGINE_BEFORE_HOME` a folder this test may fill, and
 * `GHOST_ENGINE_PROVER` the pool's prover. Where `GHOST_ENGINE_BEFORE_RECORD`
 * names a file, what came of each way is written to it: the transaction
 * and its slot, how much, and where it went; or what the prover said.
 */
import { appendFileSync } from 'node:fs';
import type { Address } from '@solana/kit';
import { afterAll, describe, expect, it } from 'vitest';
import { type EngineWallet, type Launched, FlowError, buy, land, launch, paid } from '../shared/src/ghost-engine/flows.js';
import { SUPPLY } from '../shared/src/ghost-engine/profile.js';
import { type WayOut, noteOfTheDefaultRing, ownTokenAccount, poolTokenAccount, tokenInTheOpen } from './ghost-engine-exits.js';
import { RUN } from './ghost-engine-run.js';
import { STAND_IN_PROVER, type Stand, standUp } from './ghost-engine-stand.js';

const LEDGER: string | undefined = process.env['GHOST_ENGINE_BEFORE_LEDGER'] || undefined;
const SERVICE: string | undefined = process.env['GHOST_ENGINE_SERVICE'] || undefined;
const RELATION: string | undefined = process.env['GHOST_ENGINE_RELATION'] || undefined;
const REFUND: string | undefined = process.env['GHOST_ENGINE_REFUND'] || undefined;
const HOME: string | undefined = process.env['GHOST_ENGINE_BEFORE_HOME'] || undefined;
const PROVER: string | undefined = process.env['GHOST_ENGINE_PROVER'] || undefined;
const RECORD: string | undefined = process.env['GHOST_ENGINE_BEFORE_RECORD'] || undefined;
const ALL = Boolean(RUN && LEDGER && SERVICE && RELATION && REFUND && HOME && PROVER);
const NOT_ALL = 'the run, a validator started from it with the engine\'s program of revision 6, the service built from the run, a copy of each of its two relations, a folder for the service and the pool\'s prover are not all named';

const amountOf = (tokenAccount: Uint8Array | undefined): bigint => (tokenAccount && tokenAccount.length === 165 ? new DataView(tokenAccount.buffer, tokenAccount.byteOffset).getBigUint64(64, true) : -1n);
const told = (error: unknown): string => (error instanceof FlowError ? `${error.code} at ${error.step}: ${error.message} What was said: ${error.said || 'nothing more'}` : String(error));
const oneLine = (text: string): string => text.replace(/\s+/g, ' ').slice(0, 600);

describe.skipIf(!ALL)('what the engine let through before its revision 7: a token leaving its ring, on a ledger', () => {
  let stand: Stand | undefined;
  let launched: Launched | undefined;
  /** The slot the purchase landed in: nothing paid the buyer before it. */
  let since = 0n;
  /** The buyer's own transactions, which she has to name to read her notes. */
  const own: string[] = [];
  /** How much of the token has left the pool's account. */
  let outOfThePool = 0n;
  const came = { landed: 0, notProved: 0 };
  const said: string[] = [];
  let reached = 0;
  const cameAfter = (step: number): Stand => {
    expect(reached, 'an earlier step of this file did not get through').toBe(step);
    if (!stand) throw new Error('the stand is not up');
    return stand;
  };
  /** The buyer's notes, and the one of the token she can spend: unspent, in the engine's ring. */
  const holds = async (s: Stand, wallet: EngineWallet, mint: Address) => {
    const read = await paid(wallet, s.ledger, s.config, mint, { sinceSlot: since, own });
    return { read, note: read.notes.find((one) => one.asset === mint && !one.spent && one.ring === s.program) };
  };
  /**
   * Hands a way out to the node as a wallet would. With a proof, it has to land. Without one nothing is sent:
   * what the prover said is kept, and the caller is told that nothing came of it.
   */
  const taken = async (s: Stand, name: string, wallet: EngineWallet, way: WayOut): Promise<{ readonly signature: string; readonly slot: bigint } | undefined> => {
    if (!way.proved) {
      came.notProved += 1;
      said.push(`${name}: ${oneLine(way.said)}`);
      if (RECORD) appendFileSync(RECORD, `${name}\tnot proved\t${oneLine(way.said)}\n`);
      return undefined;
    }
    const done = await land(wallet, s.ledger, 'exit', way.instructions, 400_000, {}).catch((error: unknown) => {
      throw new Error(`${name}: its proof was made, and it did not get through on the engine of revision 6: ${told(error)}`);
    });
    own.push(done.signature);
    came.landed += 1;
    return done;
  };
  afterAll(async () => {
    await stand?.stop();
  });

  it('stands on a ledger whose engine is the program of revision 6, with the service beside it and this site in front', async () => {
    expect(reached).toBe(0);
    stand = await standUp({ run: RUN ?? '', ledger: LEDGER ?? '', service: SERVICE ?? '', relation: RELATION ?? '', refund: REFUND ?? '', home: HOME ?? '', stepSlots: 8, digits: 3, prover: PROVER });
    const status = await stand.operator.status();
    expect([status.markets, status.open, status.orders]).toEqual([0n, 0n, 0n]);
    reached = 1;
  }, 300_000);

  it('launches a token and fills a purchase, as on the ledger of the launch: the buyer holds a note of the token in the engine\'s ring, and every unit of the token is in the pool\'s account', async () => {
    const s = cameAfter(1);
    launched = await launch(s.wallet('alice', 'own'), s.ledger, s.site, s.config, { name: 'Before', symbol: 'BEFORE', link: '', bps: 400 }, {});
    const bob = s.wallet('bob', 'own');
    const bought = await buy(bob, s.ledger, s.site, s.config, launched.mint, 2_000_000_000n, { toleranceBps: 300, goodForSlots: 750n });
    since = bought.slot;
    expect(await s.operator.work(), 'what the service said of its turn').toMatch(/(^| )delivered=fill-/);
    const { read, note } = await holds(s, bob, launched.mint);
    expect(read.notes.map((one) => [one.asset, one.spent, one.ring])).toEqual([[launched.mint, false, s.program]]);
    expect(note?.amount).toBe(read.tokens);
    expect([amountOf(await s.data(await poolTokenAccount(launched.mint))), await s.data(ownTokenAccount(bob.address, launched.mint))]).toEqual([SUPPLY, undefined]);
    reached = 2;
  }, 600_000);

  it('in the open: half of what she bought is paid to her own token account, by one transaction of her own note', async () => {
    const s = cameAfter(2);
    if (!launched) return;
    const bob = s.wallet('bob', 'own');
    const { read, note } = await holds(s, bob, launched.mint);
    if (!note) throw new Error('the buyer holds no note of the token');
    const amount = note.amount / 2n;
    const vault = await poolTokenAccount(launched.mint);
    const hers = ownTokenAccount(bob.address, launched.mint);
    const way = await tokenInTheOpen({ wallet: bob, program: s.program, note, number: read.number, amount, proofs: s.spend().proofs });
    const done = await taken(s, 'in_the_open', bob, way);
    if (done) {
      // The token is hers on the ledger, as any token is anybody's: the pool's account holds that much less.
      outOfThePool = amount;
      expect([amountOf(await s.data(hers)), amountOf(await s.data(vault))]).toEqual([amount, SUPPLY - amount]);
      const after = await holds(s, bob, launched.mint);
      expect(after.read.notes.map((one) => [one.amount, one.spent])).toEqual([[note.amount, true], [note.amount - amount, false]]);
      if (RECORD) appendFileSync(RECORD, `in_the_open\tlanded\t${done.signature}\t${done.slot}\t${amount}\t${hers}\t${vault}\n`);
    } else {
      expect([amountOf(await s.data(vault)), await s.data(hers)]).toEqual([SUPPLY, undefined]);
    }
    reached = 3;
  }, 600_000);

  it('without anything in the open: half of what she has left becomes a note of the pool\'s default ring, for another wallet, which reads it', async () => {
    const s = cameAfter(3);
    if (!launched) return;
    const bob = s.wallet('bob', 'own');
    const other = s.wallet('carol', 'own');
    const { read, note } = await holds(s, bob, launched.mint);
    if (!note) throw new Error('the buyer holds no note of the token');
    const amount = note.amount / 2n;
    const vault = await poolTokenAccount(launched.mint);
    const before = await paid(other, s.ledger, s.config, launched.mint, { sinceSlot: since, own });
    expect(before.notes.length).toBe(0);
    const way = await noteOfTheDefaultRing({ wallet: bob, program: s.program, note, number: read.number, amount, proofs: s.spend().proofs }, other.shielded);
    const done = await taken(s, 'to_the_default_ring', bob, way);
    if (done) {
      // Nothing moved in the open: the pool's account holds what it held. The note is the other wallet's now, and
      // names no ring: the engine's program has no say in what becomes of it.
      expect(amountOf(await s.data(vault))).toBe(SUPPLY - outOfThePool);
      const hers = await paid(other, s.ledger, s.config, launched.mint, { sinceSlot: since, own });
      expect(hers.notes.map((one) => [one.asset, one.amount, one.spent, one.ring, one.signature])).toEqual([[launched.mint, amount, false, undefined, done.signature]]);
      const after = await holds(s, bob, launched.mint);
      expect(after.note?.amount).toBe(note.amount - amount);
      if (RECORD) appendFileSync(RECORD, `to_the_default_ring\tlanded\t${done.signature}\t${done.slot}\t${amount}\t${hers.notes[0]?.leaf ?? ''}\t${vault}\n`);
    } else {
      const hers = await paid(other, s.ledger, s.config, launched.mint, { sinceSlot: since, own });
      expect(hers.notes.length).toBe(0);
    }
    expect(came.landed + came.notProved).toBe(2);
    console.log(`before: on a ledger whose engine is the program of revision 6, ${came.landed} of the 2 ways a token could leave the engine's ring landed${came.landed ? ` (${PROVER === STAND_IN_PROVER ? 'no prover made a proof: the pool of this ledger takes the hash of the statement in place of one' : `each with a proof made by the pool's prover at ${PROVER}`})` : ''}${outOfThePool ? `; in the open, ${outOfThePool} base units were paid from the pool's account to the buyer's own token account` : ''}${done ? `; with nothing in the open, ${amount} base units became a note of the pool's default ring that another wallet reads` : ''}; of ${came.notProved} the prover made no proof, and nothing of it was sent${said.length ? `: ${said.join(' || ')}` : ''}`);
    reached = 4;
  }, 600_000);
});

if (!ALL) describe('what the engine let through before its revision 7: a token leaving its ring, on a ledger', () => {
  it.skip(NOT_ALL, () => {});
});
V62B_FILE_38
(cd "$C/repo" && sha256sum -c --quiet - <<'V62B_PINS'
4e957c5454c66612c42e3377621a3b012732d7703dee27d748a71f0ce1edf06e  shared/src/ghost-engine/profile.ts
96045f5bb4af469663de4512e9f05add5418809301efa5b5f66299365092c2ad  shared/src/ghost-engine/doors.ts
3adc712764d05a4e8cbe2ec0596464a46d05fe2a0a2c011077581014e1d637d1  shared/src/ghost-engine/order.ts
d85c4b61deb18f3fe6761672541d69be0ae8f025a4dcbc86adc16703ec032106  shared/src/ghost-engine/instructions.ts
7626356594900cf9fe08f8949741e5b73cb59250d325617057f725c7fcc54d8c  shared/src/ghost-engine/draw.ts
75fe4729dfcb161df2aeb6495ebe6550d353f099a0252143ded52e468da65965  shared/src/ghost-engine/index.ts
a7f7b734c996df7851fda8811b6b7ce6ebfbd710772c9556b1e4b338da673b86  server/src/ghost-engine.ts
10d213cf79faff16b5c79b4ddfabaf794e85192a9cf5c16c3be6e4f37c87ac06  web/ghost-engine.html
0cf1c5c06b459770a3b9c8aa0f4784da228577fe5c8f98533c3740b9e22b2708  web/src/ghost-engine.ts
3d8bb69ea47edd9ec1b07eb338d64b703549ac22b7237f12ac68ba40f9b41b4e  web/src/ghost-engine.css
eda4363162a175527cd15d6ae29860aaebc73a54bbf1c0c1b4ad5ee25bef7ffa  web/src/pages/ghost-engine.ts
7ec676e5228da6ab12e11fb7e19101fc64148d22d63e057e5e0e9545f01906a4  docs/GHOST_ENGINE.md
69a06304cabdff7bf9cf43adb149db15fdf50563d7675560d20784d23de91a23  tests/ghost-engine-run.ts
96f665e185b51bbabeb29b98af8bfcb4ba2c9e5bd185592ea28a447bfdf64280  tests/ghost-engine-profile.test.ts
e215aae31d08fdf623724a7fe6077e050cf3c3017dd2794f9f62eb3ac85d3654  tests/ghost-engine-doors.test.ts
3cbfacfd60c1c0f55d43d535447db2f2c337ccc6844d2d5f847f2d555450b4e0  tests/ghost-engine-order.test.ts
60bad14c5f88add2755eaa3aebdd6663708f650aad416ce9fd614ddf30c86ae8  tests/ghost-engine-http.test.ts
b5dba375eec8838435381f0e6ab1c1939fb184569fb12aa6c8b077bc2137c776  tests/ghost-engine-web.test.ts
e42bf4762c62c5d79d8b28e3dd66769c7bf79bad496ff7367fd544ec2944f1da  tests/ghost-engine-instructions.test.ts
59253b681e5396e9d1ccc132fed49dc66acadecd1b966161d4637c9fa3965aed  tests/ghost-engine-ledger.test.ts
edd950a563cf3f1e52cacd23d74ec7ac3dffb64621c39015ed99d7cc4ea2df31  tests/ghost-engine-service.test.ts
1b60762f97db5060ee1d8c2dfb83e53d76498ed3a6303c2cc99efa53a8ab2338  shared/src/ghost-engine/mint.ts
c38e08e7d6338a29fad59ee92e11366108a2f0f3d72fadbb337c179e32fa49b9  shared/src/ghost-engine/site.ts
6a03dd28a5023bd6fc4b4007bb0d0de6ee2f3d8961aa9d95e7b424d20359a89b  shared/src/ghost-engine/flows.ts
5af96710a9ac5d4104b29c1b9bbab05d3022638feaecbab57f1eb3a772470045  web/src/ghost-engine-wallet.ts
333c57e73a29d340dc551dd2c69d4876a6417607ee87348a2bd73aecc3c2eaaa  tests/ghost-engine-pool.ts
448d3bfd1240bac44854f15301b1cb92dc19933bcd4b0c873a850538b88fe5d9  tests/ghost-engine-stand.ts
02db76add0f913b6109b5927ccdb79fecbec7247c21314ecddfe08f648d05ff2  tests/ghost-engine-mint.test.ts
5a76f81d86d5593bbeec3f30d4fa1cea7c324309706a1dbfb403f7e368ee3dcf  tests/ghost-engine-flows.test.ts
fabd751c1a2a9fc728013083fa0406f4f5781543aa78c83678e3a942294f45bf  tests/ghost-engine-launch.test.ts
47e56731780d6f7bee265e84100bca37ac9295fa53e533787d6037f610d92dd8  shared/src/ghost-engine/notes.ts
0506cf2aa4cb259a2e700eefb4235f0e3e266ffd633d3e8388cfd63d5a4d8f28  tests/ghost-engine-notes.test.ts
f5a6069d9a65e2d3def0d3fbf8e2ea282f2928068c17870993de81096cca2b39  shared/src/ghost-engine/spend.ts
f6d0eb623d49cdc1fef3c3e6549e3eca9788c4710793195bbd2ee431a6752ea3  tests/ghost-engine-tree.ts
9db40f75d44d405a397108a03a9c2275363845e77f412da7946a98d10e0dfbf3  tests/ghost-engine-spend.test.ts
28dd93cb21e459284c919f4d039de4b48c800df5b7e52a647f0204e4ec9382b5  shared/src/ghost-engine/fate.ts
47bac277cae1877a61358bb608629b7786fcc2b618cbe2fbed80a557cac67314  tests/ghost-engine-exits.ts
d1c351954c8097ac65dcf3a9601749e2583d40ee72f2c27297131dfc9f3d0d5f  tests/ghost-engine-exits.test.ts
0d206063af6006ffd275d8723ada81c951dc2213e263bf7afca5e3286b9ec2d0  tests/ghost-engine-before.test.ts
V62B_PINS
) || stop 'a file this gate wrote is not the one it pins'
cp "$C/repo/docs/GHOST_ENGINE.md" "$C/GHOST_ENGINE.md"
cat > "$C/STAYS-IN.md" <<'V62B_NOTES'
# V62B: the tokens of a launch stay in the pool, seen from the launchpad

LOCAL TEST ONLY. Test keys, a local validator made for this run, a copy of your repository. Never deploy.

## 1. What this gate is

V61B passed on your machine, on the engine of V58A. V62A changed the engine: your program is revision 7 now,
and its door for a wallet's own notes refuses a token that would leave. This gate puts the launchpad on that
engine. It needs the candidate your run of V62A made, so V62A has to pass on your machine first.

It answers three questions.

**Does everything still work on the new program?** The gate runs all of V61B again on the engine of V62A: the
launch, the purchases, the sales, the purchase from inside the pool, what became of every order, and the five
takings out of lamports. The takings out matter most here: they go through the door that changed.

**Is a token that tries to leave refused, with a real proof?** V62A showed your program refusing changed copies
that carried the proof of another transaction. Here the first buyer builds both ways out as a wallet would
that does not use your page: with the pool's SDK, signed by her, proved by your prover. Your program has to
fail both.

**Were the two ways out real?** I found the second one by reading the pool's source, and nobody had run it.
The gate starts one more ledger with your program as it was, revision 6, and takes both ways there. On your
machine that is the released pool and your prover. So this is where it shows whether a token could leave.

The gate never writes to your repository. It works on a copy inside its own folder and leaves a patch. Its
four ledgers and the service's work are in that folder. The validator and the service are stopped when the
gate ends, however it ends. It runs no browser.

No line of the launchpad's own code changes for this gate, only what two files say of themselves. What is new
is in the tests.

## 2. What was added since V61B

- **`tests/ghost-engine-exits.ts`: the two ways out, built.** Not for your page: nothing in your site makes
  these transactions for anybody. It is test code that does what a wallet could do with the pool's SDK alone.
  - In the open: a transaction of a wallet's own note that names a public transfer of the token, from the
    pool's account for it to the wallet's own token account.
  - With nothing in the open: a transaction one of whose outputs names no ring. The pool calls that its
    default ring. The pool's SDK builds such an output when it is told no ring for it.
  - It also reads an instruction as your program of revision 7 reads it, and says which error it gets.
- **Two new steps of the launch test**, on the third ledger, after everything V61B did there.
- **`tests/ghost-engine-exits.test.ts`**, on paper: your run of V62A sent eight changed copies through that
  door. They are read here from the bytes that run kept, and each has to end as that run says it ended.
- **`tests/ghost-engine-before.test.ts`**, on a fourth ledger: what the engine let through before.
- **`tests/ghost-engine-run.ts`** names your run of V62A as the run the tests are held against, and reads the
  transactions of a run that failed.
- **`docs/GHOST_ENGINE.md` and the head of `spend.ts`** say that tokens stay in, and what that does not close.

One thing the building showed. On the rail your wallets use, which hides who spends, the pool's SDK will not
send a note of the default ring to the spender's own address: that would publish who she is. So the test sends
it to another wallet's address. A holder with two wallets would do the same.

## 3. What the run shows

In my sandbox the pool's proofs are stand-ins and the pool does not check them. On your machine the pool is
the released one and your prover makes every proof.

- **On paper, against your run of V62A: 141 tests in 11 files, none skipped.** The 138 of V61B pass against the
  new run as they are. Three are new: the eight changed copies of that run, read here from their bytes, end as
  the run says: three refused for a token in the open, three for a note of the default ring, two handed to the
  pool, which failed them. None of the eight orders the run made of notes is one your program refuses.
- **The first two ledgers, as before:** 7 tests on the ledger of the run, 6 with your service beside it.
- **The third ledger: 19 steps, the 17 of V61B and two new ones.** The 20 transactions of V61B land as they
  did, on revision 7. Five of them take lamports out through the changed door.
- **The two ways out are refused there.** The first buyer states and signs both, and the proofs are asked for.
  - In the open: the node tries the transaction, and your program fails it with 0x1ced, which is 7405.
  - As a note of the default ring: your program fails it with 0x1cee, which is 7406.
  - Nothing is sent. It costs her nothing. No token account is made. Her notes are as they were, and the
    other wallet finds nothing.
- **The gate reads both refused instructions itself**, from the bytes the test handed to the node. The first
  names one public transfer of a token out of the pool. The first output of the second is written as a note of
  the default ring. By the gate's own reading, revision 7 refuses the one with 7405 and the other with 7406.
- **Every token is in the pool.** Of the launched token there are two accounts on the third ledger: the pool's,
  with the whole supply, and its creator's, with nothing. The first buyer has no token account for it.
- **The fourth ledger: what was before.** The gate checks that the engine's program on that ledger is the file
  of revision 6 from your V58A candidate, byte for byte, and not your run's. In my sandbox both ways landed:
  - In the open: half of what the buyer bought went from the pool's account to an ordinary token account of
    her wallet. The gate reads the transaction from the validator: its instruction is one revision 7 refuses.
  - With nothing in the open: half of the rest became a note that names no ring. Another wallet read it. No
    token moved on the ledger. Its instruction is one revision 7 refuses, too.
- **The whole suite of the launchpad passes with the new files in place**, and the web build has the page.

The last lines the gate prints say how many of the two ways landed on the fourth ledger on your machine.

## 4. What it does not show

- **What the pool says, on revision 7, of a token that tries to leave.** Your program fails the transaction
  before the pool is asked. That is the point of the rule. On the fourth ledger, with revision 6, the pool is
  asked.
- **A note of the default ring being spent, or paid out by the pool.** The fourth ledger shows such a note
  being made and read by its owner. Spending it is a transaction of the pool's own, outside your ring, and it
  needs a proving key your prover was not asked to hold for these gates. That the pool pays such a note out on
  its owner's word alone is what the pool's source says. This gate does not run it.
- **That tokens cannot change hands inside your ring.** They can: section 6.
- **Which of the two outcomes the fourth ledger has on your machine.** In my sandbox both ways landed, with a
  stand-in for the prover and a pool that does not check proofs. On your machine each lands, or your prover
  makes no proof of it. If it makes none, that the released circuits take such a transaction is not shown;
  your program refuses it either way.
- **The page in a browser. A sale, a purchase from inside the pool or a taking out from the page. A proof made
  anywhere but on this machine. An indexer. A real network, real funds.** As before.

## 5. What is not built

- **Selling, buying from inside the pool and taking out from the page.** All three need a route to a prover
  and a route to an indexer, and the two decisions of SOLD.md.
- **A rule for a wallet's own transactions inside your ring.** Section 6, the first question.
- **The deposit door refusing a token that has no market.** Section 6, the second question.
- **Somebody else paying for a wallet's transaction. Asking the ledger whether a note is spent. Merging
  notes. A limit on what refunds cost your service. A list of the engine's markets. Your listings. A real
  network.** As before.

## 6. What is yours to decide

Nothing new with this gate. The three questions of V62A stand, and this gate changes none of them:

| Question | If yes | If no |
|---|---|---|
| May holders pay each other in tokens inside the ring, with no fee? | nothing to do: it is so | a new design |
| Should the deposit door refuse a token that has no market? | a small change, its own gate | it stays locked |
| Is it right that SOL cannot move to the pool's default ring? | nothing to do | I see no way for SOL alone |

The first is the one that touches your fees. Nobody outside can list a token that cannot leave. Two holders
who agree can still hand tokens over inside the ring, and pay each other however they like.

Still open: the two of SOLD.md, who makes the proofs when a wallet spends from your page and who pays for its
transaction. The three of REFUNDS.md, the two of PAID.md, the two of POOL-NUMBERS.md and the rest of FLOWS.md.

And whether this patch goes into your repository. Read it first. It replaces the patch of V61B.

## 7. What is in the candidate

- `repo/`: the copy of your repository with everything added. `ghost-engine-v62b.patch`: the same as a patch.
- `GHOST_ENGINE.md`: what the launchpad's code for the engine is, as the patch adds it to `docs/`.
- `evidence/tests-against-the-run.*`: the tests on paper. `evidence/tests-on-the-ledger.*`,
  `evidence/tests-with-the-service.*`, `evidence/tests-of-the-flows.*`: the three ledgers of V61B.
- `evidence/tests-of-what-was-before.*`: the fourth ledger.
- `evidence/launch-transactions.tsv`, `launch-notes.tsv`, `launch-fates.tsv`: what the flows sent, what the
  wallets found, what became of the orders. `evidence/launch-refused.tsv`: the two ways out that were refused,
  each with the error the node named and the instruction as it was handed over.
- `evidence/before.tsv`: what came of the two ways on the fourth ledger.
- `launch/`, `service/`, `before-launch/`: what the service left on each ledger it ran beside.
- `evidence/v62b-results.sha256`: seals the candidate.

## 8. What was run here before this was sent

In my sandbox, on the gate file as it was sent:

- **The gate itself** in five kinds of shell, and once more with your versions of Node and npm.
- **209 altered records against the gate's own look at the third ledger.** The 185 of V61B, and 24 of the two
  ways out that were refused: another error, another order, a line too few or too many, an instruction for
  another door, a transfer of lamports or of nothing in the place of the token's, a note written under the
  other scheme. The check stopped at each.
- **23 altered records against the gate's own look at the fourth ledger**: another amount, slot, account or
  transaction, a way left out or said not to have been sent, and the wrong program file. It stopped at each.
- **The gate made to stop on purpose, ten ways:**
  - without a prover, and with a prover that answers every request for a proof with an error;
  - with the V58A candidate in the place of V62A's;
  - with a repository that already holds the patch of V61B;
  - with a V58A candidate that was changed, and with one that is gone;
  - with a new file changed by one character;
  - with revision 6 as the engine of the third ledger: the flows stopped where a token got out;
  - with revision 7 as the engine of the fourth ledger: the test of what was before stopped;
  - told to end with Ctrl-C while your service ran on the fourth ledger: nothing was left running.
- **The other outcome of the fourth ledger.** With the test code changed so that no proof is made for a way
  out, the gate passed and said so: your program still refused both on the third ledger, and of the fourth it
  said that neither landed and that nothing was sent.

Not run again for this gate: the 174 changes of the launchpad's own code that V61B's tests were tried with.
No line of that code changed here. And the stops of V61B that need a changed copy of the engine's candidate:
a circuit tool newer than its build, and a changed proving key. Their lines in the gate are V61B's.
V62B_NOTES
cat > "$C/DO_NOT_DEPLOY.txt" <<'NOTICE'
TEST ONLY. The launchpad's client of the GHOST engine, its transactions, its flows for a page, its reading of what a wallet was paid and of an order that was paid back, an order it makes of a note a wallet holds, the taking of lamports out of the pool for a wallet that holds a note of SOL, a purchase it makes of such a note without anything leaving the pool, its telling of what became of an order from the tags the service publishes its payments under, and all of it together with the engine's service: code and tests added to a copy of the launchpad's repository, held against a run of the engine gate V62A, whose program is revision 7, that was made on a local validator with seeded test keys, sent to local validators this gate starts itself and stops again, and run beside the engine's service, which this gate builds from that run's sources and stops again. Nothing here was deployed. The only transactions that are signed here are signed with the run's test wallets, which anybody can rebuild, and by the service with the key its test master secret makes, which is no secret; they go to a validator on this machine that listens on this machine only. None of the run's keys may be used for anything else, and none of it belongs in the repository. The tests show that the launchpad's code builds the bytes and names the accounts the engine's run sent, that a validator with the run's programs takes the launchpad's transactions as it took the run's, that the launchpad's code and the service together create, open and trade a market on a local ledger, that the flows a page of the launchpad runs launch a token from nothing, buy and ask for a creator's fees on a local ledger whose pool lets anybody add a token, that a wallet reads from that ledger, with the pool's SDK and its own viewing key, the notes a market paid it, that an order nobody filled is paid back by the service when its last slot has passed, that the pool's prover on this machine makes a proof of each of the eight orders the run made of notes when the launchpad's code asks it, that a wallet sells half of a note it bought: an order the launchpad's code makes of that note, with a proof the pool's prover on this machine made at the wallet's asking, which the service fills; that the same kind of sale with one bit of its proof turned is failed by the pool's program and never sent; that a wallet takes lamports out of the pool, a part of a note of SOL or all of it, to its own address or to another, in a transaction of its own with a proof the pool's prover on this machine made at its asking: what a sale brought, a creator's fees, and an order that was paid back; that such a transaction, changed after it was proved to take a lamport more or to pay another address, is failed by the pool's program and never sent; that a wallet whose shielded keys are derived from one signature, as a page derives them for a wallet extension, sells its whole note and takes out all that the sale brings; that a wallet buys with a note of SOL it holds in the pool: an order to buy made of that note, with a proof the pool's prover on this machine made at its asking, which the service fills, and for which no lamport moves in the open; that for each of the eighteen orders of the run, and for each of the seven orders made here, the tags a maker makes of her order's terms, of her address and of the commitment of its note stand on the notes of the one transaction that paid the order, a fill or a refund, and nowhere else; that an order nothing has paid reads as waiting while it can be filled and as lapsed afterwards; that with the engine's program of revision 7 a transaction a wallet states with the pool's SDK to pay a token of a launch out of the pool in the open, and one to make a part of a note of it a note of the pool's default ring, are failed by the engine's program when the node tries them, with its errors 7405 and 7406, and never sent, and that every unit of the launched token is in the pool's account afterwards; that the eight changed copies the run sent through the engine's door for a wallet's own notes read, from the bytes the run kept, as the run says they ended; and, on one more local ledger whose engine is the program of revision 6 taken from the run of V58A, what came of the same two transactions there: each landed, or the pool's prover on this machine made no proof of it, and the gate says which. They do not show a sale, a purchase from inside the pool or a taking out from a page, in a browser or with a wallet extension, the page writing what became of an order in a browser, a proof made anywhere but on this machine, an indexer, an order made of a note that nobody fills on a ledger, what the pool says on the engine of revision 7 of either transaction that would take a token out (the engine's program fails it before the pool is asked), a note of the pool's default ring being spent or paid out by the pool afterwards, a refund its maker builds herself, a market that completes its curve, a service that runs unattended or on a real network, or anything about real funds: none of that is built or shown here. Whoever makes the proof of a sale, of a purchase from inside the pool or of a taking out is handed all of the notes it spends and makes and the secret the wallet's nullifiers are made of; here that is a prover on this machine, and who it will be for a page is not decided. A sale is paid for by the seller's own wallet, in a transaction anybody can see: it hides how much was sold, not which wallet sold, and what the market is shown to be worth before and after tells roughly how much. The same holds for a purchase from inside the pool: no amount of it stands on the ledger, the wallet that paid for its transaction does, and the market's worth going up tells roughly how much was bought. A tag that an order's payment is published under says nothing to anybody who does not know the order; whoever is told an order's terms, its address and the commitment of its note can find what it was paid. The tokens of a launch stay in the pool as far as the engine's door tells: it refuses a public transfer of a token and an output written as a note of the pool's default ring. It does not see who owns a note: a token can still change hands inside the engine's ring, from one shielded address to another, with no market and no fee. A token that is no launch's and is deposited into the ring cannot be taken out again, and SOL of the ring cannot become a note of the default ring. A taking out hides nothing of its own: the wallet that paid for it, the address the lamports went to and how many they were are on the ledger for anybody to read. It does not name the note that was spent, and whoever watches the amounts and the times may still tell which payment it was. A note that is found is said to be unspent only as far as the transactions that were read go, and a sale, a purchase from inside the pool or a taking out is read only where the wallet says which transactions were its own. What became of an order is told only as far back as the market's transactions were read. The program id of the tests is 32 bytes nobody holds a key for. The proofs are made with test keys anybody can forge. No independent review has looked at the engine or at this code. No real funds, no public RPC, no deployment. Do not upload the run's fixtures, snapshots or work folders.
NOTICE

# ---- the five lines it adds to two files of the repository, in three places: each where the file has the line it follows, once
py - "$C/repo" <<'V62B_EDITS' || stop 'a line this gate changes in a file of the repository could not be added: the message above says which. Your repository may have moved on since this gate was written.'
import sys
from pathlib import Path
repo = Path(sys.argv[1])
EDITS = [('server/src/index.ts', "import { nativeMarketsRouter } from './native-markets.js';", ["import { ghostEngineRouter } from './ghost-engine.js';"]), ('server/src/index.ts', "  api.use('/ghost-markets', nativeMarketsRouter(env.heliusRpcUrl, limiter));", ["  // The GHOST engine's service, if one runs beside this server: GHOST_ENGINE_URL is its door, as http://127.0.0.1:port.", '  // GHOST_ENGINE_PROGRAM, GHOST_ENGINE_SERVICE_ADDRESS and GHOST_ENGINE_PLATFORM_ADDRESS say what a wallet has to know of it.', "  api.use('/ghost-engine', ghostEngineRouter(process.env['GHOST_ENGINE_URL'], limiter));"]), ('web/vite.config.ts', "        ghostMarkets: resolve(root, 'ghost-markets.html'),", ["        ghostEngine: resolve(root, 'ghost-engine.html'),"])]
for name, after, add in EDITS:
    p = repo / name; raw = p.read_bytes(); eol = '\r\n' if b'\r\n' in raw else '\n'; text = raw.decode('utf-8'); lines = text.split(eol)
    at = [i for i, l in enumerate(lines) if l == after]
    assert len(at) == 1, f'{name}: the line this gate adds after is there {len(at)} times, not once: {after.strip()[:80]}'
    assert not any(a.strip() in text for a in add), f'{name}: already has what this gate adds'
    lines[at[0] + 1:at[0] + 1] = add; p.write_bytes(eol.join(lines).encode('utf-8'))
    print(f'GHOST V62B {name}: {len(add)} line(s) added after "{after.strip()[:70]}"')
V62B_EDITS

# ---- the packages
if [[ -d "$R/node_modules/@esbuild/linux-x64" && -d "$R/node_modules/@heliuslabs/spr" && -s "$R/node_modules/.package-lock.json" ]]; then
  say 'copying the packages the repository has installed (node_modules, installed on Linux)'
  cp -a "$R/node_modules" "$C/repo/node_modules" || stop 'the installed packages could not be copied'
else
  say 'the repository has no packages installed for Linux: running npm ci --ignore-scripts in the copy (this downloads what the lock file names from the npm registry)'
  (cd "$C/repo" && npm ci --ignore-scripts --no-audit --no-fund) > "$C/evidence/npm-ci.txt" 2>&1 || { tail -n 20 "$C/evidence/npm-ci.txt" >&2; stop 'npm ci failed in the copy'; }
fi
SPR=$(py -c "import json,sys;print(json.load(open(sys.argv[1]))['version'])" "$C/repo/node_modules/@heliuslabs/spr/package.json") || stop 'the installed packages have no @heliuslabs/spr'
[[ "$SPR" == 0.9.0-alpha ]] || stop "the installed @heliuslabs/spr is $SPR, not 0.9.0-alpha"
say "node $NODE, npm $(npm --version), @heliuslabs/spr $SPR"

# ---- the two type checks of the launchpad, with the new files in place
(cd "$C/repo" && npx --no-install tsc -p tsconfig.node.json --noEmit) > "$C/evidence/typecheck-node.txt" 2>&1 || { head -n 30 "$C/evidence/typecheck-node.txt" >&2; stop 'the type check of the server and the shared code failed'; }
(cd "$C/repo" && npx --no-install tsc -p web/tsconfig.json --noEmit) > "$C/evidence/typecheck-web.txt" 2>&1 || { head -n 30 "$C/evidence/typecheck-web.txt" >&2; stop 'the type check of the web code failed'; }
say 'both type checks of the launchpad pass with the new files in place'

# ---- the tests against the run of the engine, on paper
# What the gate needs to know of a test run it takes from the report the runner writes for programs, never from
# what the runner prints for people. That is coloured wherever the kind of terminal allows it, into a file too,
# and a line with colour codes in it is not the line a pattern expects. The gate asks for no colours as well.
VITEST=(env -u FORCE_COLOR NO_COLOR=1 npx --no-install vitest run)
# What a report must say: so many test files and so many tests, every one passed and none skipped, and each of
# the named tests among them. Arguments: the report, the copy of the repository, the two numbers, the names.
report_says(){ py - "$@" <<'V62B_REPORT'
import json, os, sys
report, repo, files_wanted, tests_wanted, must = sys.argv[1], os.path.realpath(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]), sys.argv[5:]
def stop(why):
    print(f'GHOST V62B the report of the test runner: {why}', file=sys.stderr); sys.exit(1)
try:
    r = json.load(open(report, encoding='utf-8'))
except (OSError, ValueError) as e:
    stop(f'it could not be read: {e}')
files = r.get('testResults') or []
if len(files) != files_wanted or any(f.get('status') != 'passed' for f in files):
    stop(f'not all {files_wanted} test files ran and passed: ' + ', '.join(f"{os.path.basename(str(f.get('name')))} {f.get('status')}" for f in files))
tests = [(os.path.relpath(os.path.realpath(f['name']), repo), a) for f in files for a in f.get('assertionResults') or []]
states = {}
for _, a in tests:
    states[a.get('status')] = states.get(a.get('status'), 0) + 1
if states != {'passed': tests_wanted} or r.get('success') is not True:
    stop(f'not every test ran and passed (none may be skipped): {states}, and {tests_wanted} passed are wanted')
names = {' > '.join([name] + list(a.get('ancestorTitles') or []) + [a.get('title')]) for name, a in tests}
for m in must:
    if m not in names:
        stop(f'this test is not among those that passed: {m}')
print(f'GHOST V62B the test runner reports {len(files)} test file(s) and {len(tests)} tests: all passed, none skipped; the {len(must)} named tests are among them')
V62B_REPORT
}
(cd "$C/repo" && GHOST_ENGINE_RUN="$S" GHOST_ENGINE_PROVER="$PROVER_URL" NO_PROXY=127.0.0.1,localhost no_proxy=127.0.0.1,localhost "${VITEST[@]}" --reporter=verbose --reporter=json --outputFile.json="$C/evidence/tests-against-the-run.json" tests/ghost-engine-profile.test.ts tests/ghost-engine-doors.test.ts tests/ghost-engine-order.test.ts tests/ghost-engine-http.test.ts tests/ghost-engine-web.test.ts tests/ghost-engine-instructions.test.ts tests/ghost-engine-mint.test.ts tests/ghost-engine-flows.test.ts tests/ghost-engine-notes.test.ts tests/ghost-engine-spend.test.ts tests/ghost-engine-exits.test.ts) > "$C/evidence/tests-against-the-run.txt" 2>&1 || {
  show "$C/evidence/tests-against-the-run.txt" ' × |FAIL|Error'
  if plain "$C/evidence/tests-against-the-run.txt" | grep -q 'gave no proof'; then
    echo '--- the proof that was not made, in full:' >&2
    plain "$C/evidence/tests-against-the-run.txt" | grep -m 1 'gave no proof' | cut -c1-1600 >&2 || true
    echo 'Your machine made such proofs when it ran V59B, V60B and V61B, for the eight orders your run of V58A made of notes. Your run of V62A made eight orders of the same kind, and their proofs are asked for here in the same way: from JavaScript, with the SDK 0.9.0-alpha of the pool, of your prover. The line above names the order that got none now and says what the SDK or the prover said. See that the prover is running as it was then, with its four ring proving keys, and paste the line back.' >&2
  fi
  stop 'a test of the engine client failed against the run'
}
MUST=(
'tests/ghost-engine-profile.test.ts > the launch profile against a run of the engine > computes every quote the service gave from a view the script shows'
'tests/ghost-engine-doors.test.ts > the doors of the service against a run of the engine > sends every question of the run as the run sent it, and reads every answer the service gave'
'tests/ghost-engine-order.test.ts > orders and markets against a run of the engine > derives the keys the run derived'
'tests/ghost-engine-order.test.ts > orders and markets against a run of the engine > builds every public order of the run again, byte for byte'
'tests/ghost-engine-order.test.ts > orders and markets against a run of the engine > opens every body the deposits of the run carried for the service'
'tests/ghost-engine-order.test.ts > orders and markets against a run of the engine > creates every market of the run again, byte for byte: the instruction and the two notes'
'tests/ghost-engine-http.test.ts > the GHOST engine over this site > passes on nothing of what is for whoever runs the service'
'tests/ghost-engine-instructions.test.ts > instructions and transactions against a run of the engine > reads every transaction the run signed: version 1, one instruction, one signer who pays'
'tests/ghost-engine-instructions.test.ts > instructions and transactions against a run of the engine > builds the instruction of every public order of the run, with its accounts'
'tests/ghost-engine-instructions.test.ts > instructions and transactions against a run of the engine > builds the two instructions that create each market of the run, with their accounts'
'tests/ghost-engine-instructions.test.ts > instructions and transactions against a run of the engine > makes both instructions of a creation from what a creator decides and draws, and they are the run'\''s'
'tests/ghost-engine-instructions.test.ts > instructions and transactions against a run of the engine > takes every opening the service handed out at its door, and it is the instruction the creator sent'
'tests/ghost-engine-instructions.test.ts > what a wallet draws > is of the length it is used at, begins with a zero byte where it is a number of the pool, and is never the same twice'
'tests/ghost-engine-http.test.ts > what a wallet has to know of the engine, and this site'\''s routes as a page asks them > says which program and which two addresses the engine is where it was told, and that it is not connected where it was not'
'tests/ghost-engine-http.test.ts > what a wallet has to know of the engine, and this site'\''s routes as a page asks them > is asked by a page through one client, which reads every answer and takes none on trust'
'tests/ghost-engine-http.test.ts > what a wallet has to know of the engine, and this site'\''s routes as a page asks them > tells a page that the engine is not there, and refuses an opening that is no instruction'
'tests/ghost-engine-mint.test.ts > the mint of a launch > is four instructions its creator alone signs: the account, the mint, her token account, the whole supply'
'tests/ghost-engine-mint.test.ts > the mint of a launch > is read as the GHOST program reads it before it creates a market'
'tests/ghost-engine-mint.test.ts > the pool'\''s own account for a token > is created by one instruction of the pool: the accounts the pool reads, in its order, and one byte'
'tests/ghost-engine-mint.test.ts > a mint and the pool, against what a run of the engine starts with > reads the three mints of the run as ready, with the run'\''s creator still able to mint'
'tests/ghost-engine-mint.test.ts > a mint and the pool, against what a run of the engine starts with > finds the pool'\''s account for each token of the run where the run has it'
'tests/ghost-engine-mint.test.ts > a mint and the pool, against what a run of the engine starts with > reads the pool'\''s switch: off on the ledger the run starts with, on in a pool that lets anybody add a token, and nothing else is different'
'tests/ghost-engine-flows.test.ts > a transaction of a flow > says so when the node takes nothing, when the ledger fails it, and when it can no longer be confirmed'
'tests/ghost-engine-flows.test.ts > a wallet'\''s keys for a deposit > are the keys of its shielded keypair, whether the pool'\''s SDK holds that keypair or one signature of the wallet'
'tests/ghost-engine-flows.test.ts > a purchase > is one public order: its limit the estimate and the tolerance, good for so many slots, paid to the wallet'\''s shielded address'
'tests/ghost-engine-flows.test.ts > a launch > is three transactions its creator signs: the token, the market with its supply, the opening'
'tests/ghost-engine-flows.test.ts > a launch > sends nothing where the pool does not let anybody add a token, where the pool is not there, where the wallet cannot pay, and for a form the program would refuse'
'tests/ghost-engine-flows.test.ts > the opening of a market > asks for a new one when the one it sent came too late, and gives up after as many tries as it was given'
'tests/ghost-engine-flows.test.ts > the opening of a market > signs nothing the service hands out that asks for another signature, nothing in more than one instruction, and nothing for a market that is open'
'tests/ghost-engine-web.test.ts > the engine page > keeps the orders a wallet made in a browser, each wallet'\''s by itself, and reads nothing it did not write'
'tests/ghost-engine-web.test.ts > the engine page > says what a market paid a wallet: each note in its own unit, and how much of the market'\''s history was read'
'tests/ghost-engine-notes.test.ts > a transact of the pool, read from its bytes > reads what the pool'\''s SDK writes: the key and the salt, every output with its tag and its bytes, the nullifiers'
'tests/ghost-engine-notes.test.ts > a transact of the pool, read from its bytes > reads every kind of circuit the pool names, each by the length the pool'\''s SDK writes for it'
'tests/ghost-engine-notes.test.ts > a transact of the pool, read from its bytes > reads nothing where the bytes are not a transact, whole: cut short anywhere, a byte more, a kind of circuit nobody named'
'tests/ghost-engine-notes.test.ts > the transacts of a transaction > finds the transact a ring'\''s program called, with its event: every output with its place in the tree, and the ring'
'tests/ghost-engine-notes.test.ts > the transacts of a transaction > passes over an event that something else called: anybody can call the pool'\''s event instruction with bytes of their own'
'tests/ghost-engine-notes.test.ts > the transacts of a transaction > takes the true event and leaves a forged one beside it'
'tests/ghost-engine-notes.test.ts > the transacts of a transaction > says which transactions paid an order back: those that went through the engine'\''s refund door, with its payload or with a stage'
'tests/ghost-engine-notes.test.ts > a node'\''s answer, read as a transaction > refuses an answer it cannot read, and one that does not say how deep an inner instruction ran'
'tests/ghost-engine-notes.test.ts > the notes of a run of the engine, read with the pool'\''s SDK for JavaScript > reads every transact of the run'\''s ring from its bytes: 32, and their outputs are the leaves the run wrote down, each in its place'
'tests/ghost-engine-notes.test.ts > the notes of a run of the engine, read with the pool'\''s SDK for JavaScript > finds for every wallet of the run what it found with the pool'\''s SDK for Rust: the same notes, of the same tokens, in the same places, the same of them unspent'
'tests/ghost-engine-notes.test.ts > the notes of a run of the engine, read with the pool'\''s SDK for JavaScript > says of the run'\''s own transactions which paid an order back: the ones the run calls refunds, whoever sent them, with their payload or with a stage; and what a market paid a wallet says so of the notes they made'
'tests/ghost-engine-notes.test.ts > the notes of a run of the engine, read with the pool'\''s SDK for JavaScript > finds nothing in them as the ring made them: no output names its recipient, by its tag or by a key'
'tests/ghost-engine-notes.test.ts > the notes of a run of the engine, read with the pool'\''s SDK for JavaScript > leaves out a note whose number the registry does not hold, and says which number is missing'
'tests/ghost-engine-notes.test.ts > the notes of a run of the engine, read with the pool'\''s SDK for JavaScript > opens nothing with another wallet'\''s key: what one wallet finds, no other finds'
'tests/ghost-engine-flows.test.ts > what a market paid a wallet: reading the market'\''s history > reads the pool'\''s number for a token from the pool'\''s own record, and takes nothing else for one'
'tests/ghost-engine-flows.test.ts > what a market paid a wallet: reading the market'\''s history > asks for the market'\''s history a page at a time, the newest first, and reads each transaction, the oldest first'
'tests/ghost-engine-flows.test.ts > what a market paid a wallet: reading the market'\''s history > reads back to a slot and no further: nothing paid an order before the order landed'
'tests/ghost-engine-flows.test.ts > what a market paid a wallet: reading the market'\''s history > says why it read nothing: a wallet that holds no keys, a token the pool has not taken in, a transaction the ledger lists and does not hand out, a number of pages that is none'
'tests/ghost-engine-http.test.ts > what a wallet asks the ledger to read its notes, through this site'\''s relay > is passed on: a page of a market'\''s history, older than a transaction or not, and a transaction as the node has it'
'tests/ghost-engine-http.test.ts > what a wallet asks the ledger to read its notes, through this site'\''s relay > is asked a page at a time, and a page is as long as the relay serves and no longer'
'tests/ghost-engine-flows.test.ts > what a market paid a wallet: reading the market'\''s history > reads the wallet'\''s own transactions too where it says which they were: each once, and none that failed or is older than was asked'
'tests/ghost-engine-notes.test.ts > the notes of a run of the engine, read with the pool'\''s SDK for JavaScript > reads the same where a market'\''s history leaves out the orders that were made of notes, if the wallet says which transactions were its own, in whatever order it names them'
'tests/ghost-engine-flows.test.ts > a sale: an order made of a note the wallet holds > is one transaction of the engine that the wallet states, signs the digest of, has proved and pays for: the site is asked what it would get, and told the wallet'\''s address'
'tests/ghost-engine-flows.test.ts > a sale: an order made of a note the wallet holds > is refused before anything is asked: a wallet that cannot spend, a note that is not the market'\''s or was spent, an amount the note does not hold'
'tests/ghost-engine-flows.test.ts > a sale: an order made of a note the wallet holds > stops where this site has no price, the wallet has no lamports for the fees, the service does not take the address, or the pool has not taken the token in'
'tests/ghost-engine-flows.test.ts > a sale: an order made of a note the wallet holds > says so and sends nothing where the note'\''s place or the proof cannot be had'
'tests/ghost-engine-spend.test.ts > an order made of a note > makes the market an order note of the note'\''s own token with the terms on it, gives the rest back to its maker, and leaves empty what the proof has more'
'tests/ghost-engine-spend.test.ts > an order made of a note > refuses an order of nothing, of more than the note holds, and a seed or a tag that is not 32 bytes'
'tests/ghost-engine-spend.test.ts > an order made of a note > publishes each note under the key of the transaction, and no recipient'\''s key in the clear'
'tests/ghost-engine-spend.test.ts > the orders a run of the engine made of notes, stated again with the pool'\''s SDK for JavaScript > states every one of them as the run stated it, and builds its instruction: the run'\''s, byte for byte, with the run'\''s own proof in it'
'tests/ghost-engine-spend.test.ts > lamports that leave the pool > gives the rest back to the note'\''s owner as a note of SOL in the engine'\''s ring, and makes no note at all where the whole note leaves'
'tests/ghost-engine-spend.test.ts > lamports that leave the pool > refuses a note that is not of SOL, nothing, more than the note holds, and a seed or a tag that is not 32 bytes'
'tests/ghost-engine-spend.test.ts > lamports that leave the pool > puts the amount and the address into what the owner signs: another amount or another address is another digest, and the same notes'
'tests/ghost-engine-spend.test.ts > lamports that leave the pool > is carried by the engine'\''s instruction for a wallet'\''s own notes, with the pool'\''s account of lamports and the address after the accounts of an order'
'tests/ghost-engine-flows.test.ts > lamports out of the pool: a note of SOL the wallet holds > is one transaction of the engine that the wallet states, signs the digest of, has proved and pays for: it names the lamports and the address, and nobody else is asked anything'
'tests/ghost-engine-flows.test.ts > lamports out of the pool: a note of SOL the wallet holds > is refused before anything is asked: a wallet that cannot spend, a note that is not of SOL in the engine'\''s ring or was spent, lamports the note does not hold, and what is no address'
'tests/ghost-engine-flows.test.ts > lamports out of the pool: a note of SOL the wallet holds > stops where an address that holds nothing would get less than the ledger wants an account to hold, and where the wallet has no lamports for the fees'
'tests/ghost-engine-flows.test.ts > lamports out of the pool: a note of SOL the wallet holds > says so and sends nothing where the note'\''s place or the proof cannot be had, or the node does not take the transaction'
'tests/ghost-engine-notes.test.ts > what became of an order: the tags the service publishes what it pays under > is 31 bytes of SHA-256 over the service'\''s words, the terms, the address and the note, after a zero byte; anything else of the order makes another'
'tests/ghost-engine-notes.test.ts > what became of an order: the tags the service publishes what it pays under > finds the transaction that paid an order among those that went through the engine'\''s market door or its refund door, and says which it was'
'tests/ghost-engine-notes.test.ts > what became of an order: the tags the service publishes what it pays under > takes nothing else for a payment: another door, another ring, a transaction that failed, an event the pool did not record, and no copy of a tag in a later transaction'
'tests/ghost-engine-notes.test.ts > what became of an order: the tags the service publishes what it pays under > says of an order nothing paid whether it can still be filled: waiting until its last slot, lapsed after'
'tests/ghost-engine-notes.test.ts > what became of an order: the tags the service publishes what it pays under > is read from a market'\''s history the oldest transaction first, whatever the ledger lists that failed, and against the slot the ledger is at'
'tests/ghost-engine-notes.test.ts > the notes of a run of the engine, read with the pool'\''s SDK for JavaScript > says of every order of the run what became of it, by its tags alone: the transaction that spent the order'\''s note, a fill or a refund, or none; and makes the note of every public order again from what its maker kept'
'tests/ghost-engine-flows.test.ts > a purchase from inside the pool: an order to buy, made of a note of SOL the wallet holds > is one transaction of the engine that the wallet states, signs the digest of, has proved and pays for: the site is asked what the lamports would buy, and told the wallet'\''s address'
'tests/ghost-engine-flows.test.ts > a purchase from inside the pool: an order to buy, made of a note of SOL the wallet holds > is refused before anything is asked: a wallet that cannot spend, a note that is not of SOL in the engine'\''s ring or was spent, lamports the note does not hold'
'tests/ghost-engine-flows.test.ts > a purchase from inside the pool: an order to buy, made of a note of SOL the wallet holds > stops where this site has no price, the wallet has no lamports for the fees or the service does not take the address, and says so and sends nothing where the note'\''s place or the proof cannot be had'
'tests/ghost-engine-web.test.ts > the engine page > makes the terms and the note of an order again from what the browser kept, and says in words what became of it'
'tests/ghost-engine-web.test.ts > the engine page > asks the ledger for a page of a history and for a transaction once in one look, and again for what it could not have'
'tests/ghost-engine-exits.test.ts > the door for a wallet'\''s own notes, against a run of the engine > reads each of the eight changed copies of the run as the engine'\''s program did: six it refused, for a token in the open or for a note of the pool'\''s default ring, and two it handed to the pool'
'tests/ghost-engine-exits.test.ts > the door for a wallet'\''s own notes, against a run of the engine > finds nothing the program refuses in the eight orders the run made of notes: no public transfer of a token, and every output under the scheme of a ring'
'tests/ghost-engine-exits.test.ts > the door for a wallet'\''s own notes, against a run of the engine > reads nothing where the bytes are not such an instruction: another door, another instruction of the pool, or bytes that end too soon'
)
report_says "$C/evidence/tests-against-the-run.json" "$C/repo" 11 141 "${MUST[@]}" || stop 'the tests against the run: the report of the test runner does not say what this gate needs. The line above says what is missing.'
plain "$C/evidence/tests-against-the-run.txt" | grep -E '^(doors|profile|notes|refunds|fates|spend|exits): ' > "$C/evidence/counted-against-the-run.txt" || stop 'the tests did not say how much of the run they held the code against'
grep -q '^doors: ' "$C/evidence/counted-against-the-run.txt" || stop 'the test of the doors did not say how many questions of the run it sent'
grep -q '^profile: ' "$C/evidence/counted-against-the-run.txt" || stop 'the test of the quotes did not say how many quotes of the run it computed'
grep -q '^notes: ' "$C/evidence/counted-against-the-run.txt" || stop 'the test of the notes did not say how many transacts of the run it read and what the wallets of the run found'
grep -q '^refunds: ' "$C/evidence/counted-against-the-run.txt" || stop 'the test of the notes did not say which transactions of the run paid an order back'
grep -q '^fates: ' "$C/evidence/counted-against-the-run.txt" || stop 'the test of the notes did not say of how many orders of the run it told what became of them'
grep -q '^spend: ' "$C/evidence/counted-against-the-run.txt" || stop 'the test of the orders made of notes did not say how many orders of the run it stated again'
grep -q '^exits: ' "$C/evidence/counted-against-the-run.txt" || stop 'the test of the door for the notes of a wallet did not say how many changed copies of the run it read'
grep -qF "$PROVED_ON_PAPER" "$C/evidence/counted-against-the-run.txt" || stop "the test of the orders made of notes does not say that $PROVED_ON_PAPER"
sed 's/^/GHOST V62B /' "$C/evidence/counted-against-the-run.txt"
say "on paper: the 141 tests pass against the run of the engine, none skipped. Every instruction of the run that the launchpad builds is built with the run's accounts"

# ---- the service, built here from the sources of the run
# The sources are the run's own, which its seal covers: the common code, the service's client for a node, its
# front door, the service, and the two relations the common code includes. The crates they need are the ones the
# engine gate built in this workspace: only these sources are compiled, and nothing is downloaded. The relation
# folders are copied with their builds, because the service makes its application proofs in them: a fill, an
# opening and a payment of fees in the one, the refund of an order in the other.
mkdir -p "$C/bin"
[[ -s "$S/host/Cargo.toml" && -s "$S/host/Cargo.lock" && -s "$S/host/src/bin/ghost-service.rs" && -s "$S/circuit/src/lib.rs" && -s "$S/refund/src/lib.rs" && -x "$S/tools/xark" && -s "$S/fixtures/master.txt" ]] || stop 'the V62A candidate does not hold the sources of the service, the circuit tool and the test master secret'
(cd "$S" && tar cf - host/Cargo.toml host/Cargo.lock host/src circuit refund) | (cd "$C" && tar xf -) || stop 'the sources of the service could not be copied from the run'
[[ -s "$C/circuit/target/xark/ghost-amm-note-binding/pk.bin" && -s "$C/circuit/target/xark/ghost-amm-note-binding/vk.bin" ]] || stop 'the V62A candidate does not hold the build of the market relation with its test keys'
[[ -s "$C/refund/target/xark/ghost-amm-note-binding/pk.bin" && -s "$C/refund/target/xark/ghost-amm-note-binding/vk.bin" ]] || stop 'the V62A candidate does not hold the build of the refund relation with its test keys'
# The circuit tool builds a relation again before it proves in it, if it takes the build for older than what it
# was built from: a source the build lists that is newer than the build or gone, a source in the folder that is
# newer, or the tool itself being newer than the build. In the service's bare surroundings that build would fail,
# in the middle of a test, with nothing said about why. So it is looked for here, by the tool's own rule. It
# happens when the V62A candidate was copied or restored after its gate made it: its files then have other dates.
current(){ py - "$1" "$S/tools/xark" "$2" <<'V62B_CURRENT'
import os, sys
folder, tool, which = sys.argv[1], sys.argv[2], sys.argv[3]
build = os.path.join(folder, 'target', 'xark', 'ghost-amm-note-binding')
def no(why):
    print(f'GHOST V62B the {which} relation: {why}', file=sys.stderr); sys.exit(1)
try:
    made = os.stat(os.path.join(build, 'circuit.xbc')).st_mtime_ns
    with open(os.path.join(build, 'deps'), encoding='utf-8') as f: listed = [l for l in f.read().splitlines() if l]
except OSError as e:
    no(f'its build could not be read: {e}')
for path in listed:
    try:
        if os.stat(path).st_mtime_ns > made: no(f'{path}, which the build was made from, is newer than the build')
    except OSError:
        no(f'{path}, which the build was made from, is gone')
inside = [os.path.join(folder, 'Cargo.toml')] + [os.path.join(d, f) for d, _, files in os.walk(os.path.join(folder, 'src')) for f in files]
for path in inside + [tool]:
    try:
        if os.stat(path).st_mtime_ns > made: no(f'{path} is newer than the build')
    except OSError as e:
        no(f'{path} could not be read: {e}')
V62B_CURRENT
}
current "$C/circuit" market || stop 'the build of the market relation in the V62A candidate would not be taken for current by the circuit tool: the line above says why. Run the gate V62A again and give this gate the candidate it makes.'
current "$C/refund" refund || stop 'the build of the refund relation in the V62A candidate would not be taken for current by the circuit tool: the line above says why. Run the gate V62A again and give this gate the candidate it makes.'
say 'building the service from the sources of the run (only they are compiled: the crates they need are the ones the engine gate built here)'
(cd "$C/host" && local_run env CARGO_TARGET_DIR="$W/host/target" cargo build --release --locked --offline --bin ghost-service) > "$C/evidence/build-service.txt" 2>&1 || { tail -n 30 "$C/evidence/build-service.txt" >&2; stop 'the service did not build from the sources of the run (evidence/build-service.txt has all of it)'; }
# The file cargo leaves is the one of the package it built last under that name. That it built this one, here, is
# in what it said; the file is copied at once, and the copy is what runs.
grep -Fq "Compiling ghost-atomic-cpi-host v0.1.0 ($C/host)" "$C/evidence/build-service.txt" || stop 'cargo did not say that it compiled the service from the sources in this folder'
[[ -x "$W/host/target/release/ghost-service" ]] || stop 'the build left no service'
cp "$W/host/target/release/ghost-service" "$C/bin/ghost-service" || stop 'the service could not be copied into this folder'
say "the service is built: $(sha256sum "$C/bin/ghost-service" | cut -c1-16)... ($(wc -c < "$C/bin/ghost-service") bytes)"

# ---- the validator the run was made on: the binary that run recorded, and nothing found on PATH
mapfile -t VINFO < <(py - "$S/evidence/validator.json" "${GHOST_TEST_VALIDATOR:-}" <<'V62B_VALIDATOR'
import hashlib, json, os, re, subprocess, sys
record, override = sys.argv[1], sys.argv[2]
WANT = re.compile(r'^solana-test-validator 4\.3\.2(\s|$)')
try:
    r = json.load(open(record, encoding='utf-8'))
except (OSError, ValueError):
    r = {}
path = override or str(r.get('path') or '')
def out(*lines):
    print('\n'.join(lines)); sys.exit(0)
if not path or not os.path.isabs(path) or not os.path.isfile(path) or not os.access(path, os.X_OK):
    out('MISSING', path or '-', '-')
try:
    said = subprocess.run([path, '--version'], stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, errors='replace', timeout=120,
                          env={'PATH': os.environ.get('PATH', ''), 'HOME': os.environ.get('HOME', '/'), 'LANG': 'C.UTF-8'}).stdout.strip().splitlines()
except (OSError, subprocess.SubprocessError) as e:
    said = [f'could not be run: {e}']
line = said[0] if said else 'said nothing of its version'
if not WANT.match(line):
    out('VERSION', path, line)
with open(path, 'rb') as f:
    digest = hashlib.sha256(f.read()).hexdigest()
if not override and digest != r.get('sha256'):
    out('CHANGED', path, line)
out('OK', path, line)
V62B_VALIDATOR
)
[[ ${#VINFO[@]} == 3 ]] || stop 'the validator of the run could not be looked for'
case "${VINFO[0]}" in
  OK) ;;
  MISSING) stop "the validator the run V62A was made on is not where that run found it (${VINFO[1]}). Find the pinned Agave 4.3.2 binary with:  find \"\$HOME\" -maxdepth 6 -path '*/agave/solana-release/bin/solana-test-validator'  and put GHOST_TEST_VALIDATOR=<that path> in front of the same command";;
  VERSION) stop "this is not the pinned Agave 4.3.2 solana-test-validator: ${VINFO[1]} says: ${VINFO[2]}";;
  CHANGED) stop "the file at ${VINFO[1]} is not the validator the run V62A was made on: its digest is another. If it is the pinned Agave 4.3.2 all the same, put GHOST_TEST_VALIDATOR=${VINFO[1]} in front of the same command";;
  *) stop 'the validator of the run could not be looked for';;
esac
VALIDATOR=${VINFO[1]}
# The three programs and the starting accounts are the run's own files, read where they are. The addresses the
# programs are loaded at are the ones the run wrote down. A block of ports nobody listens on is taken; the
# validator listens on this machine only, and its faucet gives nothing.
SPP_ID=ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW; TOKEN_ID=TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA; APP_ID=6gBq2J7rg3x2ic1de6QBSXq5WLfuaLfswGz7tvmKkz6P
[[ -s "$S/spp.so" && -s "$S/token.so" && -s "$S/sbf/ghost_atomic_cpi_gate.so" && -s "$S/genesis/programs.tsv" && -d "$S/genesis/validator-accounts" ]] || stop 'the V62A candidate does not hold the three programs and the starting accounts of its run'
# Starts the validator anew, on a ledger of its own in this gate's folder: the first argument is the name of
# that ledger. A second names the folder of starting accounts, where it is not the run's own, and a third says
# in words what those accounts are. When it returns, the validator answers at $LEDGER.
start_validator(){
  local name=$1 accounts=${2:-} what=${3:-} engine=${4:-} programs="the run's three programs"
  [[ -n "$accounts" ]] || accounts="$S/genesis/validator-accounts"
  [[ -n "$what" ]] || what="the run's"
  if [[ -n "$engine" ]]; then programs="the run's pool and token program, and for the engine the program of revision 6"; else engine="$S/sbf/ghost_atomic_cpi_gate.so"; fi
  read -r RPC_PORT FAUCET_PORT GOSSIP_PORT DYNAMIC_LO DYNAMIC_HI GENESIS_MINT PROGRAM_IDS ACCOUNTS < <(py - "$S/genesis/programs.tsv" "$accounts" <<'V62B_PORTS'
import hashlib, os, random, socket, sys
def block_free(base):
    held = []
    try:
        for port in range(base, base + 64):
            for kind in (socket.SOCK_STREAM, socket.SOCK_DGRAM):
                s = socket.socket(socket.AF_INET, kind); held.append(s); s.bind(('0.0.0.0', port))
        return True
    except OSError:
        return False
    finally:
        for s in held: s.close()
bases = list(range(20000, 32000, 64)); random.SystemRandom().shuffle(bases)
base = next(b for b in bases if block_free(b))
a = '123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz'
def b58(raw):
    n = int.from_bytes(raw, 'big'); m = ''
    while n: n, d = divmod(n, 58); m = a[d] + m
    return '1' * (len(raw) - len(raw.lstrip(b'\x00'))) + m
rows = [l.split('\t') for l in open(sys.argv[1]).read().splitlines()]
assert [r[0] for r in rows] == ['pool', 'token_program', 'program'] and [r[2] for r in rows] == ['spp.so', 'token.so', 'sbf/ghost_atomic_cpi_gate.so']
print(base, base + 2, base + 3, base + 8, base + 63, b58(hashlib.sha256(b'ghost-v62b-keyless-local-genesis-mint').digest()), ','.join(b58(bytes.fromhex(r[1])) for r in rows), sum(1 for f in os.listdir(sys.argv[2]) if f.endswith('.json')))
V62B_PORTS
  ) || stop 'no block of free ports was found, or the run did not write down its programs as this gate expects'
  [[ "$RPC_PORT" =~ ^[0-9]+$ && "$FAUCET_PORT" =~ ^[0-9]+$ && "$GOSSIP_PORT" =~ ^[0-9]+$ && "$DYNAMIC_LO" =~ ^[0-9]+$ && "$DYNAMIC_HI" =~ ^[0-9]+$ && -n "$GENESIS_MINT" && "$ACCOUNTS" =~ ^[0-9]+$ ]] || stop 'no block of free ports was found'
  [[ "$PROGRAM_IDS" == "$SPP_ID,$TOKEN_ID,$APP_ID" ]] || stop 'the addresses of the three programs the run wrote down are not the ones this gate loads them at'
  mkdir -p "$C/home"
  say "starting the validator the run was made on (${VINFO[2]}), anew, from $what $ACCOUNTS starting accounts and $programs; it listens on 127.0.0.1:$RPC_PORT only (ledger $C/$name)"
  env -i HOME="$C/home" PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb NO_PROXY=127.0.0.1,localhost \
    "$VALIDATOR" --ledger "$C/$name" --reset --quiet --bind-address 127.0.0.1 --rpc-port "$RPC_PORT" --faucet-port "$FAUCET_PORT" \
    --gossip-port "$GOSSIP_PORT" --dynamic-port-range "$DYNAMIC_LO-$DYNAMIC_HI" \
    --faucet-per-request-sol-cap 0 --faucet-per-time-sol-cap 0 --mint "$GENESIS_MINT" \
    --warp-slot 64 --ticks-per-slot 64 \
    --upgradeable-program "$SPP_ID" "$S/spp.so" none --upgradeable-program "$TOKEN_ID" "$S/token.so" none \
    --upgradeable-program "$APP_ID" "$engine" none \
    --account-dir "$accounts" > "$C/evidence/$name.validator.txt" 2>&1 &
  VPID=$!
  LEDGER="http://127.0.0.1:$RPC_PORT"
  py - "$LEDGER" "$VPID" > "$C/evidence/$name.txt" <<'V62B_READY' || { tail -n 20 "$C/evidence/$name.validator.txt" >&2; stop "the validator did not come up (its last lines are above; evidence/$name.validator.txt has all of them)"; }
import json, os, sys, time, urllib.request
url, pid = sys.argv[1], int(sys.argv[2])
direct = urllib.request.build_opener(urllib.request.ProxyHandler({}))
def call(method, params=()):
    request = urllib.request.Request(url, json.dumps({'jsonrpc': '2.0', 'id': 1, 'method': method, 'params': list(params)}).encode(), {'content-type': 'application/json'})
    with direct.open(request, timeout=5) as answer:
        return json.load(answer).get('result')
deadline = time.time() + 180
while True:
    try:
        os.kill(pid, 0)
    except OSError:
        print('the validator ended before it answered', file=sys.stderr); sys.exit(1)
    try:
        if call('getHealth') == 'ok': break
    except (OSError, ValueError):
        pass
    if time.time() > deadline:
        print('the validator did not answer within three minutes', file=sys.stderr); sys.exit(1)
    time.sleep(0.25)
version = (call('getVersion') or {}).get('solana-core')
if version != '4.3.2':
    print(f'the validator says it is {version}', file=sys.stderr); sys.exit(1)
print(f"version={version} genesis={call('getGenesisHash')} slot={call('getSlot', [{'commitment': 'confirmed'}])}")
V62B_READY
  say "the validator answers: $(cat "$C/evidence/$name.txt")"
}
# Stops the validator and takes its ledger away again but for its genesis file: the argument is the ledger's name.
end_validator(){
  local name=$1
  stop_validator
  [[ -s "$C/$name/genesis.bin" ]] || stop 'the validator left no genesis file'
  (cd "$C" && sha256sum "$name/genesis.bin" > "evidence/$name.genesis.sha256") || stop 'the genesis file of the ledger could not be read'
  find "$C/$name" -mindepth 1 -maxdepth 1 ! -name genesis.bin -exec rm -rf {} +
  find "$C/home" -maxdepth 0 -exec rm -rf {} +
  say "the validator was stopped; its ledger was removed again but for its genesis file (what it said is in evidence/$name.validator.txt)"
}
# What a service left in its work folder: a journal, no witness, and its application proofs, each with the
# statement it proves. The circuit tool verifies each one again: the refund of an order under the key of the
# refund relation, everything else under the key of the market relation. Arguments: the folder of the service in
# the candidate, how many proofs of an opening, of a fill, of the payment of a fee ledger and of a refund there
# must be, and those numbers in words.
proofs_of(){
  local folder=$1 want=$2 words=$3 p name relation size proofs=0 opened=0 filled=0 claimed=0 back=0
  [[ -s "$C/$folder/work/journal.tsv" ]] || stop 'the service left no journal'
  [[ -z $(find "$C/$folder/work" -name '*.json' -print -quit) ]] || stop 'a witness was left in the work folder of the service'
  for p in "$C/$folder"/work/*.proof; do
    [[ -s "$p/proof.bin" && -s "$p/public_inputs.bin" ]] || stop "the service left a proof without its statement: $p"
    name=$(basename "$p" .proof)
    relation=circuit; size=1064
    case "$name" in open-*) opened=$((opened + 1));; fill-*) filled=$((filled + 1));; claim-*) claimed=$((claimed + 1));; refund-*) back=$((back + 1)); relation=refund; size=200;; *) stop "the service left a proof of a kind this gate does not know: $name";; esac
    # (The statement of a refund is 200 bytes long, any other 1064: a proof of the one kind is none of the other.)
    [[ $(wc -c < "$p/public_inputs.bin") == "$size" ]] || stop "the statement of the proof $name is not of the length its relation has"
    (cd "$C/$relation" && "$S/tools/xark" verify --proof "$p/proof.bin" --public-inputs "$p/public_inputs.bin") > "$C/evidence/verify-$folder-$name.txt" 2>&1 || stop "the circuit tool did not verify the proof $name (evidence/verify-$folder-$name.txt)"
    grep -Fq 'Proof verified' "$C/evidence/verify-$folder-$name.txt" || stop "the circuit tool did not report the proof $name as verified"
    proofs=$((proofs + 1))
  done
  [[ "$opened $filled $claimed $back" == "$want" ]] || stop "the service left $opened proofs of an opening, $filled of a fill, $claimed of a payment of a fee ledger and $back of a refund, not $want"
  say "the circuit tool verified again the $proofs application proofs the service made: $words"
}
start_validator ledger

# ---- the launchpad's transactions on that ledger
: > "$C/evidence/ledger-transactions.tsv"
(cd "$C/repo" && GHOST_ENGINE_RUN="$S" GHOST_ENGINE_LEDGER="$LEDGER" GHOST_ENGINE_LEDGER_RECORD="$C/evidence/ledger-transactions.tsv" NO_PROXY=127.0.0.1,localhost no_proxy=127.0.0.1,localhost "${VITEST[@]}" --reporter=verbose --reporter=json --outputFile.json="$C/evidence/tests-on-the-ledger.json" tests/ghost-engine-ledger.test.ts) > "$C/evidence/tests-on-the-ledger.txt" 2>&1 || { show "$C/evidence/tests-on-the-ledger.txt" ' × |FAIL|Error'; stop "on the ledger, something did not go as it went in the run (evidence/tests-on-the-ledger.txt has all of it, evidence/validator.stdout.txt what the validator said)"; }
ON_LEDGER=(
'tests/ghost-engine-ledger.test.ts > an account of another ledger > is told from the run'\''s by more than the slot in it'
'tests/ghost-engine-ledger.test.ts > the transactions of this repository on a ledger > finds a validator of the run'\''s version, with the three programs and a ledger that is new'
'tests/ghost-engine-ledger.test.ts > the transactions of this repository on a ledger > brings the ring up as the run did: its registration and its activation, sent again'
'tests/ghost-engine-ledger.test.ts > the transactions of this repository on a ledger > creates the three markets of the run: each account is the run'\''s but for the slot it was created in'
'tests/ghost-engine-ledger.test.ts > the transactions of this repository on a ledger > deposits what the run deposited before its first market opened: after each, the tree is the run'\''s'
'tests/ghost-engine-ledger.test.ts > the transactions of this repository on a ledger > places every public order of the run: the pool holds the lamports of each, and its maker paid them and the fee'
'tests/ghost-engine-ledger.test.ts > the transactions of this repository on a ledger > refuses a launch from nothing before anything is signed: the pool of this ledger does not let just anybody add a token'
)
report_says "$C/evidence/tests-on-the-ledger.json" "$C/repo" 1 7 "${ON_LEDGER[@]}" || stop 'the tests on the ledger: the report of the test runner does not say what this gate needs. The line above says what is missing.'
plain "$C/evidence/tests-on-the-ledger.txt" | grep -E '^ledger: ' > "$C/evidence/counted-on-the-ledger.txt" || stop 'the test on the ledger did not say how many transactions were confirmed'
sed 's/^/GHOST V62B /' "$C/evidence/counted-on-the-ledger.txt"
# The gate asks the validator itself: for every transaction the test wrote down, what the ledger holds under
# that signature, and whether it is the run's transaction of that name.
py - "$LEDGER" "$C/evidence/ledger-transactions.tsv" "$S/snapshots" <<'V62B_LEDGER' || stop 'what the validator holds is not what the test said it sent. The line above says what is not.'
import base64, json, sys, urllib.request
from pathlib import Path
url, record, snaps = sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3])
def stop(why):
    print(f'GHOST V62B the ledger: {why}', file=sys.stderr); sys.exit(1)
direct = urllib.request.build_opener(urllib.request.ProxyHandler({}))
def call(method, params):
    request = urllib.request.Request(url, json.dumps({'jsonrpc': '2.0', 'id': 1, 'method': method, 'params': params}).encode(), {'content-type': 'application/json'})
    try:
        with direct.open(request, timeout=30) as answer:
            got = json.load(answer)
    except (OSError, ValueError) as e:
        stop(f'{method}: the validator did not answer: {e}')
    if 'error' in got: stop(f"{method}: {got['error']}")
    return got.get('result')
def read(t, what):
    """A transaction of version 1 with one instruction and one signer, as it is sent: who pays, what it offers
    and asks for, its program, its accounts, each with what the transaction lets be done to it, and its data."""
    if len(t) < 42 + 64 or t[0] != 0x81: stop(f'{what}: not a transaction of version 1')
    signers, signers_only_read, only_read = t[1], t[2], t[3]
    if (signers, signers_only_read) != (1, 0) or int.from_bytes(t[4:8], 'little') != 0b1111 or t[40] != 1:
        stop(f'{what}: not one signer who pays, one instruction and the three values a header of this engine configures')
    n = t[41]; at = 42; keys = [t[at + 32 * i:at + 32 * i + 32] for i in range(n)]; at += 32 * n
    offered = int.from_bytes(t[at:at + 8], 'little'); units = int.from_bytes(t[at + 8:at + 12], 'little'); loaded = int.from_bytes(t[at + 12:at + 16], 'little'); at += 16
    if at + 4 > len(t): stop(f'{what}: too short')
    program, count, size = t[at], t[at + 1], int.from_bytes(t[at + 2:at + 4], 'little'); at += 4
    places = list(t[at:at + count]); data = t[at + count:at + count + size]
    if at + count + size + 64 != len(t) or max(places + [program]) >= n: stop(f'{what}: its length is not what its header says')
    may = lambda i: (i < signers, i < signers - signers_only_read or signers <= i < n - only_read)
    return dict(payer=keys[0], offered=offered, units=units, loaded=loaded, program=keys[program], accounts=[(keys[i],) + may(i) for i in places], data=data)
rows = [l.split('\t') for l in record.read_text().splitlines() if l]
if not rows or any(len(r) != 4 or r[3] not in ('built', 'taken') for r in rows) or len({r[0] for r in rows}) != len(rows): stop('the record of what was sent is not one line for each transaction')
of_run = {f.name[4:-len('.tx.bin')]: f for f in snaps.glob('[0-9][0-9][0-9]-*.tx.bin')}
script = [l.split('\t') for l in (snaps / 'script.tsv').read_text().splitlines() if l]
orders = [l[3] for l in script if l[2] == 'public']
creations = sorted(n for n in of_run if n.startswith('create_')); supplies = sorted(n for n in of_run if n.startswith('supply_'))
how = {r[0]: r[3] for r in rows}
for name in creations + supplies + orders:
    if how.get(name) != 'built': stop(f"{name} is not among the transactions whose instruction the launchpad's code built")
for name in ('registration', 'activation'):
    if how.get(name) != 'taken': stop(f'{name} is not among the transactions that were sent')
if len(creations) != 3 or len(supplies) != 3 or len(orders) < 10: stop('the run does not hold three creations, three deposits of a supply and ten public orders')
slot_of = {}
for name, signature, slot, _ in rows:
    if name not in of_run: stop(f'{name}: the run has no transaction of that name')
    got = call('getTransaction', [signature, {'encoding': 'base64', 'maxSupportedTransactionVersion': 1, 'commitment': 'confirmed'}])
    if got is None: stop(f'{name}: the validator has no transaction {signature}')
    if got['meta']['err'] is not None: stop(f"{name}: it failed on the ledger: {got['meta']['err']}")
    if str(got['slot']) != slot: stop(f"{name}: it is in slot {got['slot']}, and the test wrote down {slot}")
    here = read(base64.b64decode(got['transaction'][0]), name); run = read(of_run[name].read_bytes(), f"the run's {name}")
    for part in ('payer', 'offered', 'units', 'loaded', 'program', 'accounts', 'data'):
        if here[part] != run[part]: stop(f"{name}: its {part} is not that of the run's transaction")
    if got['meta']['fee'] != 5000 + here['offered']: stop(f"{name}: it cost {got['meta']['fee']} lamports, not 5000 and the {here['offered']} it offered")
    slot_of[name] = (int(slot), run)
# Every market's account, read here once more: the run's, but for the slot it was created in.
a = '123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz'
def b58(raw):
    n = int.from_bytes(raw, 'big'); m = ''
    while n: n, d = divmod(n, 58); m = a[d] + m
    return '1' * (len(raw) - len(raw.lstrip(b'\x00'))) + m
for name in creations:
    slot, run = slot_of[name]; want = next(snaps.glob(f'[0-9][0-9][0-9]-{name}.market.bin')).read_bytes()
    got = call('getAccountInfo', [b58(run['accounts'][0][0]), {'encoding': 'base64', 'commitment': 'confirmed'}])
    if got is None or got.get('value') is None: stop(f'{name}: the ledger has no account of the market')
    have = base64.b64decode(got['value']['data'][0])
    if len(have) != len(want) or have[:672] != want[:672] or have[680:] != want[680:] or int.from_bytes(have[672:680], 'little') != slot:
        stop(f"{name}: the market's account is not the run's but for the slot it was created in")
built = sum(1 for r in rows if r[3] == 'built')
print(f"GHOST V62B the validator holds all {len(rows)} transactions, and each succeeded. Each is the run's transaction of its name in who pays, what it asks for and offers, its program, its accounts and its data: {built} with an instruction the launchpad's code built, {len(rows) - built} with one taken from the run. The three market accounts are the run's but for the slot each was created in")
V62B_LEDGER
end_validator ledger

# ---- the launchpad and the service together, on a second ledger that is new
start_validator ledger-service
mkdir -p "$C/service"
: > "$C/evidence/service-transactions.tsv"
(cd "$C/repo" && GHOST_ENGINE_RUN="$S" GHOST_ENGINE_LEDGER="$LEDGER" GHOST_ENGINE_SERVICE="$C/bin/ghost-service" GHOST_ENGINE_RELATION="$C/circuit" GHOST_ENGINE_REFUND="$C/refund" GHOST_ENGINE_SERVICE_HOME="$C/service" GHOST_ENGINE_LEDGER_RECORD="$C/evidence/service-transactions.tsv" NO_PROXY=127.0.0.1,localhost no_proxy=127.0.0.1,localhost "${VITEST[@]}" --reporter=verbose --reporter=json --outputFile.json="$C/evidence/tests-with-the-service.json" tests/ghost-engine-service.test.ts) > "$C/evidence/tests-with-the-service.txt" 2>&1 || {
  show "$C/evidence/tests-with-the-service.txt" ' × |FAIL|Error'
  if [[ -s "$C/service/service.stderr.txt" ]]; then echo '--- the last lines the service said:' >&2; tail -n 8 "$C/service/service.stderr.txt" >&2; fi
  if grep -q 'the local prover returned no ring proof' "$C/service/service.stderr.txt" 2>/dev/null; then echo 'The local prover returned no ring proof: the line that says so names the proof and gives the answer of the prover. If the answer is about a missing key file, the prover needs the four ring proving keys in its folder.' >&2; fi
  stop "with the service, something did not go as the launchpad's code expects (evidence/tests-with-the-service.txt has all of it, service/service.stderr.txt what the service said, service/work/journal.tsv what it did)"
}
stop_service
WITH_SERVICE=(
'tests/ghost-engine-service.test.ts > the launchpad and the service on a ledger > brings the ring up, starts the service beside the ledger, and puts this site in front of its door'
'tests/ghost-engine-service.test.ts > the launchpad and the service on a ledger > creates a market the run does not have, and is told that it cannot be opened before its supply is there'
'tests/ghost-engine-service.test.ts > the launchpad and the service on a ledger > opens it: the opening the service makes, asked for through this site and sent by the creator'
'tests/ghost-engine-service.test.ts > the launchpad and the service on a ledger > fills a purchase: the estimate is this repository'\''s own, and the price moves to where the launch profile puts it'
'tests/ghost-engine-service.test.ts > the launchpad and the service on a ledger > fills a second purchase, of another trader, from where the first left the market'
'tests/ghost-engine-service.test.ts > the launchpad and the service on a ledger > pays the creator her share of the fees when she asks for it through this site, and the price does not move'
)
report_says "$C/evidence/tests-with-the-service.json" "$C/repo" 1 6 "${WITH_SERVICE[@]}" || stop 'the tests with the service: the report of the test runner does not say what this gate needs. The line above says what is missing.'
plain "$C/evidence/tests-with-the-service.txt" | grep -E '^service: ' > "$C/evidence/counted-with-the-service.txt" || stop 'the test with the service did not say what was sent and what the service did'
sed 's/^/GHOST V62B /' "$C/evidence/counted-with-the-service.txt"
# Every application proof the service made is still in its work folder, with the statement it proves. The circuit
# tool verifies each one again, under the key of the market relation. No witness was left behind. (No order of
# this ledger lapses: the service pays nothing back here.)
proofs_of service '1 2 1 0' 'an opening, two fills, the payment of a fee ledger'
# The gate asks the validator itself: for every transaction the launchpad's code sent, and for every transaction
# the service's wallet paid for.
py - "$LEDGER" "$C/evidence/service-transactions.tsv" "$S/snapshots" "$S/fixtures/roles.txt" <<'V62B_TOGETHER' || stop 'what the validator holds is not what the launchpad and the service are said to have done. The line above says what is not.'
import base64, json, sys, urllib.request
from pathlib import Path
url, record, snaps, roles_file = sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3]), Path(sys.argv[4])
def stop(why):
    print(f'GHOST V62B the ledger: {why}', file=sys.stderr); sys.exit(1)
direct = urllib.request.build_opener(urllib.request.ProxyHandler({}))
def call(method, params):
    request = urllib.request.Request(url, json.dumps({'jsonrpc': '2.0', 'id': 1, 'method': method, 'params': params}).encode(), {'content-type': 'application/json'})
    try:
        with direct.open(request, timeout=30) as answer:
            got = json.load(answer)
    except (OSError, ValueError) as e:
        stop(f'{method}: the validator did not answer: {e}')
    if 'error' in got: stop(f"{method}: {got['error']}")
    return got.get('result')
def read(t, what):
    """A transaction of version 1 with one instruction and one signer, as it is sent: who pays, what it offers
    and asks for, its program, its accounts, each with what the transaction lets be done to it, and its data."""
    if len(t) < 42 + 64 or t[0] != 0x81: stop(f'{what}: not a transaction of version 1')
    signers, signers_only_read, only_read = t[1], t[2], t[3]
    if (signers, signers_only_read) != (1, 0) or int.from_bytes(t[4:8], 'little') != 0b1111 or t[40] != 1:
        stop(f'{what}: not one signer who pays, one instruction and the three values a header of this engine configures')
    n = t[41]; at = 42; keys = [t[at + 32 * i:at + 32 * i + 32] for i in range(n)]; at += 32 * n
    offered = int.from_bytes(t[at:at + 8], 'little'); units = int.from_bytes(t[at + 8:at + 12], 'little'); loaded = int.from_bytes(t[at + 12:at + 16], 'little'); at += 16
    if at + 4 > len(t): stop(f'{what}: too short')
    program, count, size = t[at], t[at + 1], int.from_bytes(t[at + 2:at + 4], 'little'); at += 4
    places = list(t[at:at + count]); data = t[at + count:at + count + size]
    if at + count + size + 64 != len(t) or max(places + [program]) >= n: stop(f'{what}: its length is not what its header says')
    may = lambda i: (i < signers, i < signers - signers_only_read or signers <= i < n - only_read)
    return dict(payer=keys[0], offered=offered, units=units, loaded=loaded, program=keys[program], accounts=[(keys[i],) + may(i) for i in places], data=data)
a = '123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz'
def b58(raw):
    n = int.from_bytes(raw, 'big'); m = ''
    while n: n, d = divmod(n, 58); m = a[d] + m
    return '1' * (len(raw) - len(raw.lstrip(b'\x00'))) + m
wallet = {l.split()[0]: bytes.fromhex(l.split()[1]) for l in roles_file.read_text().splitlines() if l.strip()}
for who in ('creator', 'bob', 'carol', 'service'):
    if len(wallet.get(who, b'')) != 32: stop(f'the run does not name the wallet of {who}')
GHOST = bytes([84]) * 32
def landed(signature, what, slot=None):
    got = call('getTransaction', [signature, {'encoding': 'base64', 'maxSupportedTransactionVersion': 1, 'commitment': 'confirmed'}])
    if got is None: stop(f'{what}: the validator has no transaction {signature}')
    if got['meta']['err'] is not None: stop(f"{what}: it failed on the ledger: {got['meta']['err']}")
    if slot is not None and str(got['slot']) != slot: stop(f"{what}: it is in slot {got['slot']}, and the test wrote down {slot}")
    t = read(base64.b64decode(got['transaction'][0]), what)
    if got['meta']['fee'] != 5000 + t['offered']: stop(f"{what}: it cost {got['meta']['fee']} lamports, not 5000 and the {t['offered']} it offered")
    return t, got['meta']['fee']
rows = [l.split('\t') for l in record.read_text().splitlines() if l]
if [r[0] for r in rows] != ['registration', 'activation', 'create', 'supply', 'opening', 'order_of_bob', 'order_of_carol'] or any(len(r) != 3 for r in rows):
    stop(f'the record of what the launchpad sent is not its seven transactions in their order: {[r[0] for r in rows]}')
sent = {name: landed(signature, name, slot)[0] for name, signature, slot in rows}
# The ring is brought up with the run's own two instructions.
for name in ('registration', 'activation'):
    run = read(next(snaps.glob(f'[0-9][0-9][0-9]-{name}.tx.bin')).read_bytes(), f"the run's {name}")
    for part in ('payer', 'offered', 'units', 'loaded', 'program', 'accounts', 'data'):
        if sent[name][part] != run[part]: stop(f"{name}: its {part} is not that of the run's transaction")
# What the launchpad's code built: each goes to the GHOST program, from the wallet that is to pay for it.
market = sent['create']['accounts'][0][0]
for name, who, first, units in (('create', 'creator', [4], 60000), ('supply', 'creator', [2, 18], 200000), ('opening', 'creator', [24], 500000), ('order_of_bob', 'bob', [2, 18], 200000), ('order_of_carol', 'carol', [2, 18], 200000)):
    t = sent[name]
    if t['program'] != GHOST or list(t['data'][:len(first)]) != first: stop(f'{name}: it is not the instruction of the GHOST program it is said to be')
    if t['payer'] != wallet[who]: stop(f'{name}: it was not paid for by the wallet of {who}')
    if t['units'] != units or t['offered'] != units // 1000: stop(f"{name}: it asks for {t['units']} units and offers {t['offered']} lamports")
if sent['opening']['accounts'][0][0] != market: stop('the opening is not of the market that was created')
# What the service did: its wallet paid for three transactions, each a market door that carries its payload, on
# that market, and each succeeded.
listed = call('getSignaturesForAddress', [b58(wallet['service']), {'commitment': 'confirmed', 'limit': 1000}]) or []
if len(listed) != 3 or any(x.get('err') is not None for x in listed): stop(f"the wallet of the service is named in {len(listed)} transactions, {sum(1 for x in listed if x.get('err') is not None)} of them failed; three that succeeded are expected")
paid = 0
for x in listed:
    t, fee = landed(x['signature'], 'a delivery of the service'); paid += fee
    if t['payer'] != wallet['service'] or t['program'] != GHOST or list(t['data'][:1]) != [24] or t['accounts'][0][0] != market:
        stop('a transaction of the service is not a market door with its payload on the market that was created')
# A delivery costs the service the fee of its transaction and what the pool takes for a transaction of a ring:
# 10,500 lamports in every run of the engine so far. The wallet started with 400 SOL.
balance = call('getBalance', [b58(wallet['service']), {'commitment': 'confirmed'}])['value']; spent = 400_000_000_000 - balance
if spent != 3 * 10_500 or paid != 3 * 5_500: stop(f'the three deliveries cost the wallet of the service {spent} lamports, {paid} of them fees of the ledger; 31500 and 16500 are expected')
account = call('getAccountInfo', [b58(market), {'encoding': 'base64', 'commitment': 'confirmed'}])
if account is None or account.get('value') is None or account['value']['owner'] != b58(GHOST): stop('the ledger has no account of the market that belongs to the GHOST program')
print(f"GHOST V62B the validator holds the {len(rows)} transactions the launchpad's code sent, each succeeded and each is what it is said to be: the ring's two from the run, a creation, the deposit of a supply, the opening the service made, two public orders. The wallet of the service paid for 3 transactions, each a market door with its payload on that market, and each succeeded; they cost it {spent} lamports")
V62B_TOGETHER
end_validator ledger-service

# ---- the flows a page runs, on a third ledger whose pool lets anybody add a token
# The starting accounts are the run's own files but for one: the pool's configuration with its one switch on. The
# pool of the run has numbered three tokens, and the counter it takes the next number from is the run's own. The
# launchpad's own helper makes the one account; the gate then looks at the folder itself.
mkdir -p "$C/accounts-open-pool" "$C/launch"
cp "$S/genesis/validator-accounts/"*.json "$C/accounts-open-pool/" || stop 'the starting accounts of the run could not be copied'
(cd "$C/repo" && GHOST_ENGINE_RUN="$S" npx --no-install tsx tests/ghost-engine-pool.ts "$C/accounts-open-pool") > "$C/evidence/open-pool.txt" 2>&1 || { tail -n 20 "$C/evidence/open-pool.txt" >&2; stop 'the starting accounts of a pool that lets anybody add a token could not be made'; }
py - "$S/genesis/validator-accounts" "$C/accounts-open-pool" <<'V62B_OPEN' || stop "the starting accounts of the third ledger are not the run's but for the one switch. The line above says what is not."
import base64, json, os, sys
run, made = sys.argv[1], sys.argv[2]
def stop(why):
    print(f'GHOST V62B the starting accounts: {why}', file=sys.stderr); sys.exit(1)
def load(folder):
    out = {}
    for name in sorted(os.listdir(folder)):
        if not name.endswith('.json'): stop(f'{folder} holds something that is no account file: {name}')
        try:
            with open(os.path.join(folder, name), encoding='utf-8') as f: j = json.load(f)
            a = j['account']
            if j['pubkey'] + '.json' != name or a['data'][1] != 'base64' or a['executable'] is not False: stop(f'{name} is not an account file of the kind the run wrote')
            out[j['pubkey']] = (a['owner'], a['lamports'], base64.b64decode(a['data'][0]))
        except (OSError, ValueError, KeyError, TypeError, IndexError):
            stop(f'{name} could not be read as an account file')
    return out
before, after = load(run), load(made)
new = sorted(set(after) - set(before)); gone = sorted(set(before) - set(after)); changed = sorted(k for k in before if k in after and before[k] != after[k])
if gone or new or len(changed) != 1: stop(f'{len(new)} accounts were added, {len(gone)} taken away and {len(changed)} changed; one changed and nothing else is expected')
POOL = 'ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW'
owner, lamports, data = after[changed[0]]; was = before[changed[0]]
differ = [i for i in range(len(data)) if i >= len(was[2]) or data[i] != was[2][i]]
if owner != POOL or (owner, lamports) != was[:2] or len(data) != 166 or len(was[2]) != 166 or data[0] != 3 or differ != [163] or (was[2][163], data[163]) != (0, 1):
    stop('the account that was changed is not the configuration of the pool with its last switch turned on and nothing else')
# The counter the pool numbers its tokens with is the run's, untouched: the one account of the pool with 16 bytes
# that begin with a 6. It stands at 5: the run's pool has numbered three tokens, 2, 3 and 4.
counters = [k for k, (o, _, d) in after.items() if o == POOL and len(d) == 16 and d[0] == 6]
if len(counters) != 1 or after[counters[0]] != before.get(counters[0]) or after[counters[0]][2] != bytes([6, 0, 0, 0, 0, 0, 0, 0, 5, 0, 0, 0, 0, 0, 0, 0]):
    stop("the counter of the pool's tokens is not the run's own, standing at 5")
registered = sorted(int.from_bytes(d[40:48], 'little') for o, _, d in after.values() if o == POOL and len(d) == 48 and d[0] == 5)
if registered != [2, 3, 4]: stop(f"the pool of the run has not numbered its three tokens 2, 3 and 4: {registered}")
print(f"GHOST V62B the third ledger starts with the run's {len(before)} accounts but for one: in the pool's configuration {changed[0]} one byte is another (byte 163, 0 to 1: anybody may add a token). Nothing else differs. The pool has numbered three tokens, and its counter {counters[0]} stands at 5")
V62B_OPEN
start_validator ledger-flows "$C/accounts-open-pool" 'these'
: > "$C/evidence/launch-transactions.tsv"
: > "$C/evidence/launch-notes.tsv"
: > "$C/evidence/launch-fates.tsv"
: > "$C/evidence/launch-refused.tsv"
(cd "$C/repo" && GHOST_ENGINE_RUN="$S" GHOST_ENGINE_OPEN_LEDGER="$LEDGER" GHOST_ENGINE_SERVICE="$C/bin/ghost-service" GHOST_ENGINE_RELATION="$C/circuit" GHOST_ENGINE_REFUND="$C/refund" GHOST_ENGINE_LAUNCH_HOME="$C/launch" GHOST_ENGINE_PROVER="$PROVER_URL" GHOST_ENGINE_LEDGER_RECORD="$C/evidence/launch-transactions.tsv" GHOST_ENGINE_NOTES_RECORD="$C/evidence/launch-notes.tsv" GHOST_ENGINE_FATES_RECORD="$C/evidence/launch-fates.tsv" GHOST_ENGINE_REFUSED_RECORD="$C/evidence/launch-refused.tsv" NO_PROXY=127.0.0.1,localhost no_proxy=127.0.0.1,localhost "${VITEST[@]}" --reporter=verbose --reporter=json --outputFile.json="$C/evidence/tests-of-the-flows.json" tests/ghost-engine-launch.test.ts) > "$C/evidence/tests-of-the-flows.txt" 2>&1 || {
  show "$C/evidence/tests-of-the-flows.txt" ' × |FAIL|Error'
  if plain "$C/evidence/tests-of-the-flows.txt" | grep -q 'the sale did not get through'; then
    echo '--- the sale, in full:' >&2
    plain "$C/evidence/tests-of-the-flows.txt" | grep -m 1 'the sale did not get through' | cut -c1-1600 >&2 || true
    echo 'The line above says at which step the sale stopped and what was said there: by the SDK of the pool, by your prover, or by the node. Your machine ran the three sales of this gate when it ran V61B, on the engine of V58A. Here they go through the door of revision 7, which lets a sale through as it was. Paste the line back.' >&2
  fi
  if plain "$C/evidence/tests-of-the-flows.txt" | grep -q 'the lamports did not get out'; then
    echo '--- the lamports that did not get out, in full:' >&2
    plain "$C/evidence/tests-of-the-flows.txt" | grep -m 1 'the lamports did not get out' | cut -c1-1600 >&2 || true
    echo 'Your machine took lamports out five times when it ran V60B and V61B, with these steps as they are here, through the program of revision 6. Here they go through the door of revision 7, which is to let lamports through as before: if the line above names the error 0x1ced or 0x1cee, the new program refused what it must let through, and that is a finding. The line says at which step it stopped and what was said there: by the SDK of the pool, by your prover, or by the node. Paste it back.' >&2
  fi
  if plain "$C/evidence/tests-of-the-flows.txt" | grep -q 'the purchase from inside the pool did not get through'; then
    echo '--- the purchase from inside the pool, in full:' >&2
    plain "$C/evidence/tests-of-the-flows.txt" | grep -m 1 'the purchase from inside the pool did not get through' | cut -c1-1600 >&2 || true
    echo 'Your machine ran this step when it ran V61B: an order to buy, stated and signed here, proved by your prover at the asking of JavaScript, through the door a sale goes through. The line above says at which step it stopped now and what was said there: by the SDK of the pool, by your prover, or by the node. Paste it back.' >&2
  fi
  if plain "$C/evidence/tests-of-the-flows.txt" | grep -q "must not get through"; then
    echo '--- a way out of your ring that got through, or was not refused as it must be:' >&2
    plain "$C/evidence/tests-of-the-flows.txt" | grep -m 2 -E "must not get through|Program [1-9A-HJ-NP-Za-km-z]+ failed" | cut -c1-1600 >&2 || true
    echo 'The engine of this ledger is to refuse a transaction that would take a token out of your ring: in the open with its error 0x1ced, as a note of the default ring of the pool with 0x1cee. The lines above say what came of it instead. If a token left, the program on this ledger is not revision 7, or its rule has a hole: keep the candidate and paste the lines back.' >&2
  fi
  if [[ -s "$C/launch/service.stderr.txt" ]]; then echo '--- the last lines the service said:' >&2; tail -n 8 "$C/launch/service.stderr.txt" >&2; fi
  if grep -q 'the local prover returned no ring proof' "$C/launch/service.stderr.txt" 2>/dev/null; then echo 'The local prover returned no ring proof: the line that says so names the proof and gives the answer of the prover. If the answer is about a missing key file, the prover needs the four ring proving keys in its folder.' >&2; fi
  stop "the flows did not go as they should on the third ledger (evidence/tests-of-the-flows.txt has all of it, launch/service.stderr.txt what the service said, launch/work/journal.tsv what it did)"
}
stop_service
OF_THE_FLOWS=(
'tests/ghost-engine-launch.test.ts > a launch from nothing, a purchase and a creator'\''s fees, on a ledger > stands on a ledger whose pool lets anybody add a token, with the service beside it and this site in front'
'tests/ghost-engine-launch.test.ts > a launch from nothing, a purchase and a creator'\''s fees, on a ledger > launches a token from nothing: three transactions of a wallet the run gave no market, and the market is open at 30 SOL'
'tests/ghost-engine-launch.test.ts > a launch from nothing, a purchase and a creator'\''s fees, on a ledger > fills the purchase of a wallet of this site'\''s own kind: the limit is the estimate and a tolerance'
'tests/ghost-engine-launch.test.ts > a launch from nothing, a purchase and a creator'\''s fees, on a ledger > fills the purchase of a wallet that holds only what a wallet extension gives a page: keys derived from one signature'
'tests/ghost-engine-launch.test.ts > a launch from nothing, a purchase and a creator'\''s fees, on a ledger > leaves an order alone whose limit the market'\''s true price is above: filled at the true price, or not at all'
'tests/ghost-engine-launch.test.ts > a launch from nothing, a purchase and a creator'\''s fees, on a ledger > pays the creator her share of the fees when she asks for it through this site'
'tests/ghost-engine-launch.test.ts > a launch from nothing, a purchase and a creator'\''s fees, on a ledger > pays back the order nobody filled when its last slot has passed: the service does, by itself, and its maker finds the note'
'tests/ghost-engine-launch.test.ts > a launch from nothing, a purchase and a creator'\''s fees, on a ledger > sells half of what a buyer bought: an order made of her note, stated and signed here and proved by the pool'\''s prover; the service fills it, and she finds the SOL'
'tests/ghost-engine-launch.test.ts > a launch from nothing, a purchase and a creator'\''s fees, on a ledger > gets nothing through with anything else where the proof goes: the pool'\''s program fails a sale that carries the proof with one bit turned, nothing is sent, and the note is still hers'
'tests/ghost-engine-launch.test.ts > a launch from nothing, a purchase and a creator'\''s fees, on a ledger > takes half of what the sale brought out of the pool, to the seller'\''s own address: one transaction that she alone signs; the lamports are hers on the ledger, and the rest is a note of hers again'
'tests/ghost-engine-launch.test.ts > a launch from nothing, a purchase and a creator'\''s fees, on a ledger > takes the rest out whole, to an address that held nothing: no note is made, and the address holds exactly what left the pool'
'tests/ghost-engine-launch.test.ts > a launch from nothing, a purchase and a creator'\''s fees, on a ledger > lets nobody who carries the transaction change how many lamports leave or where they go: the pool'\''s program fails both, and then the order that was paid back is taken out as it was proved'
'tests/ghost-engine-launch.test.ts > a launch from nothing, a purchase and a creator'\''s fees, on a ledger > takes a creator'\''s fees out of the pool, to her own address'
'tests/ghost-engine-launch.test.ts > a launch from nothing, a purchase and a creator'\''s fees, on a ledger > does both for a wallet that holds only what a wallet extension gives a page: it sells its whole note, the service fills the order, and it takes out all that the sale brought'
'tests/ghost-engine-launch.test.ts > a launch from nothing, a purchase and a creator'\''s fees, on a ledger > sells half of what the first buyer has left, and buys again with half of what that brings, from inside the pool: an order to buy made of her note of SOL, which the service fills; no lamport of it stands on the ledger'
'tests/ghost-engine-launch.test.ts > a launch from nothing, a purchase and a creator'\''s fees, on a ledger > says of every order what became of it, by the tags of its payment alone: filled or paid back, in the transaction in which its maker found what it was paid'
'tests/ghost-engine-launch.test.ts > a launch from nothing, a purchase and a creator'\''s fees, on a ledger > lets no token out of the pool in the open: a transaction of the first buyer'\''s own note that would pay half of it to her token account, stated and signed with the pool'\''s SDK alone, is failed by the engine'\''s program; nothing is sent, and nothing left'
'tests/ghost-engine-launch.test.ts > a launch from nothing, a purchase and a creator'\''s fees, on a ledger > lets no token out of the engine'\''s ring without anything in the open either: a transaction that would make half of the same note a note of the pool'\''s default ring, for another wallet, is failed by the engine'\''s program; nothing is sent, and nobody finds anything'
'tests/ghost-engine-launch.test.ts > a launch from nothing, a purchase and a creator'\''s fees, on a ledger > takes a launch up again from its token, and opens nothing twice'
)
report_says "$C/evidence/tests-of-the-flows.json" "$C/repo" 1 19 "${OF_THE_FLOWS[@]}" || stop 'the tests of the flows: the report of the test runner does not say what this gate needs. The line above says what is missing.'
plain "$C/evidence/tests-of-the-flows.txt" | grep -E '^flows: ' > "$C/evidence/counted-of-the-flows.txt" || stop 'the test of the flows did not say what was sent and what the service did'
sed 's/^/GHOST V62B /' "$C/evidence/counted-of-the-flows.txt"
# The proof of the sale was made where this gate said the prover is: the test says of the sale who proved it.
grep -qF "$PROVED_BY" "$C/evidence/counted-of-the-flows.txt" || stop "the test of the flows does not say of the sale that $PROVED_BY"
# (Six fills: of the two purchases, of the two sales, and of the sale and the purchase from inside the pool. The
# proofs of the orders made of notes and of the takings out are proofs of the pool and not application proofs:
# the service did not make them, and the pool's program verified each when its transaction landed.)
proofs_of launch '2 6 1 1' 'two openings, six fills, the payment of a fee ledger, the refund of an order'
# The gate asks the validator itself: for every transaction the flows sent, instruction by instruction, for every
# transaction the service's wallet paid for, for the accounts the two launches left, for the lamports each taking
# out moved and the accounts they moved between, for the histories of the wallets that sent anything, and for
# every note a wallet found: the transaction that made it, read here, by this gate's own reading of the pool's
# instruction, and the door of the engine it went through. And for what became of every order: the tag of what it
# was paid, made here again, on the output of the delivery that came for it.
[[ $(wc -l < "$C/evidence/launch-notes.tsv") == 12 ]] || stop 'the test of the flows did not write down the twelve notes the wallets found'
[[ $(wc -l < "$C/evidence/launch-fates.tsv") == 7 ]] || stop 'the test of the flows did not write down what became of the seven orders'
[[ $(wc -l < "$C/evidence/launch-refused.tsv") == 2 ]] || stop 'the test of the flows did not write down the two ways out that were refused'
py - "$LEDGER" "$C/evidence/launch-transactions.tsv" "$S/snapshots" "$S/fixtures/roles.txt" "$S/genesis/validator-accounts" "$C/evidence/launch-notes.tsv" "$C/evidence/launch-fates.tsv" "$C/evidence/launch-refused.tsv" <<'V62B_FLOWS' || stop 'what the validator holds is not what the flows are said to have done. The line above says what is not.'
import base64, hashlib, json, os, sys, urllib.request
from pathlib import Path
url, record, snaps, roles_file, start, found_file, fates_file, refused_file = sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3]), Path(sys.argv[4]), sys.argv[5], Path(sys.argv[6]), Path(sys.argv[7]), Path(sys.argv[8])
def stop(why):
    print(f'GHOST V62B the ledger: {why}', file=sys.stderr); sys.exit(1)
direct = urllib.request.build_opener(urllib.request.ProxyHandler({}))
def call(method, params):
    request = urllib.request.Request(url, json.dumps({'jsonrpc': '2.0', 'id': 1, 'method': method, 'params': params}).encode(), {'content-type': 'application/json'})
    try:
        with direct.open(request, timeout=30) as answer:
            got = json.load(answer)
    except (OSError, ValueError) as e:
        stop(f'{method}: the validator did not answer: {e}')
    if 'error' in got: stop(f"{method}: {got['error']}")
    return got.get('result')
def read(t, what):
    """A transaction of version 1 with one signer, as it is sent: who pays, what it offers and asks for, and its
    instructions in their order, each with its program, its accounts, each account with what the transaction
    lets be done to it, and its data. After the addresses come the headers of all instructions, four bytes each,
    and then what each instruction holds."""
    if len(t) < 42 + 64 or t[0] != 0x81: stop(f'{what}: not a transaction of version 1')
    signers, signers_only_read, only_read, count, n = t[1], t[2], t[3], t[40], t[41]
    if (signers, signers_only_read) != (1, 0) or int.from_bytes(t[4:8], 'little') != 0b1111 or count < 1:
        stop(f'{what}: not one signer who pays, at least one instruction and the three values a header of this engine configures')
    at = 42; keys = [t[at + 32 * i:at + 32 * i + 32] for i in range(n)]; at += 32 * n
    if at + 16 + 4 * count + 64 > len(t): stop(f'{what}: too short')
    offered = int.from_bytes(t[at:at + 8], 'little'); units = int.from_bytes(t[at + 8:at + 12], 'little'); loaded = int.from_bytes(t[at + 12:at + 16], 'little'); at += 16
    heads = [(t[at + 4 * i], t[at + 4 * i + 1], int.from_bytes(t[at + 4 * i + 2:at + 4 * i + 4], 'little')) for i in range(count)]; at += 4 * count
    may = lambda i: (i < signers, i < signers - signers_only_read or signers <= i < n - only_read)
    instructions = []
    for program, accounts, size in heads:
        if at + accounts + size + 64 > len(t): stop(f'{what}: its length is not what its headers say')
        places = list(t[at:at + accounts]); data = t[at + accounts:at + accounts + size]; at += accounts + size
        if max(places + [program]) >= n: stop(f'{what}: it names an address it does not carry')
        instructions.append(dict(program=keys[program], accounts=[(keys[i],) + may(i) for i in places], data=data))
    if at + 64 != len(t): stop(f'{what}: its length is not what its headers say')
    return dict(payer=keys[0], offered=offered, units=units, loaded=loaded, instructions=instructions)
a = '123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz'
def b58(raw):
    n = int.from_bytes(raw, 'big'); m = ''
    while n: n, d = divmod(n, 58); m = a[d] + m
    return '1' * (len(raw) - len(raw.lstrip(b'\x00'))) + m
def unb58(text):
    n = 0
    for c in text: n = n * 58 + a.index(c)
    return n.to_bytes(32, 'big')
wallet = {l.split()[0]: bytes.fromhex(l.split()[1]) for l in roles_file.read_text().splitlines() if l.strip()}
for who in ('alice', 'bob', 'carol', 'stranger', 'relayer', 'service'):
    if len(wallet.get(who, b'')) != 32: stop(f'the run does not name the wallet of {who}')
GHOST = bytes([84]) * 32; POOL = unb58('ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW'); TOKEN = unb58('TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA')
SYSTEM = bytes(32); ASSOCIATED = unb58('ATokenGPvbdGVxr1b2hvZbsiqW5xWH25efTNsLJA8knL'); SUPPLY = 1_000_000_000_000_000
def landed(signature, what, slot=None):
    got = call('getTransaction', [signature, {'encoding': 'base64', 'maxSupportedTransactionVersion': 1, 'commitment': 'confirmed'}])
    if got is None: stop(f'{what}: the validator has no transaction {signature}')
    if got['meta']['err'] is not None: stop(f"{what}: it failed on the ledger: {got['meta']['err']}")
    if slot is not None and str(got['slot']) != slot: stop(f"{what}: it is in slot {got['slot']}, and the test wrote down {slot}")
    t = read(base64.b64decode(got['transaction'][0]), what)
    if got['meta']['fee'] != 5000 + t['offered']: stop(f"{what}: it cost {got['meta']['fee']} lamports, not 5000 and the {t['offered']} it offered")
    return t, got['meta']['fee']
def account(address, what):
    got = call('getAccountInfo', [b58(address), {'encoding': 'base64', 'commitment': 'confirmed'}])
    if got is None or got.get('value') is None: stop(f'the ledger has no {what}')
    return unb58(got['value']['owner']), base64.b64decode(got['value']['data'][0])
EXITS = [('exit_of_bob', 'bob'), ('exit_whole_of_bob', 'bob'), ('exit_of_the_order_paid_back', 'stranger'), ('exit_of_the_fees', 'alice'), ('exit_of_carol', 'carol')]
WANT = ['registration', 'activation', 'token', 'market', 'opening', 'order_of_bob', 'order_of_carol', 'order_left_alone', 'sale_of_bob', 'exit_of_bob', 'exit_whole_of_bob', 'exit_of_the_order_paid_back', 'exit_of_the_fees', 'sale_of_carol', 'exit_of_carol', 'sale_again_of_bob', 'purchase_with_a_note_of_bob', 'token_of_the_second', 'market_of_the_second', 'opening_of_the_second']
rows = [l.split('\t') for l in record.read_text().splitlines() if l]
if [r[0] for r in rows] != WANT or any(len(r) != 3 for r in rows):
    stop(f'the record of what the flows sent is not their twenty transactions in their order: {[r[0] for r in rows]}')
sent = {name: landed(signature, name, slot)[0] for name, signature, slot in rows}
# The ring is brought up with the run's own two instructions.
for name in ('registration', 'activation'):
    run = read(next(snaps.glob(f'[0-9][0-9][0-9]-{name}.tx.bin')).read_bytes(), f"the run's {name}")
    if sent[name] != run: stop(f"{name}: it is not the run's transaction")
def shape(name, who, programs, units):
    t = sent[name]
    if t['payer'] != wallet[who]: stop(f'{name}: it was not paid for by the wallet of {who}')
    if [i['program'] for i in t['instructions']] != programs: stop(f"{name}: its {len(t['instructions'])} instructions are not of the programs it is said to be made of")
    if t['units'] != units or t['offered'] != units // 1000: stop(f"{name}: it asks for {t['units']} units and offers {t['offered']} lamports")
    return t['instructions']
def a_launch(token, market, opening, who):
    """The three transactions of a launch, and what they left: returns the mint and the market's account."""
    creator = wallet[who]
    account_of_mint, mint_itself, own_account, supply, pool_account = shape(token, who, [SYSTEM, TOKEN, ASSOCIATED, TOKEN, POOL], 100000)
    mint = mint_itself['accounts'][0][0]
    if bytes(mint_itself['data'][:35]) != bytes([20, 6]) + creator + bytes([0]) or any(mint_itself['data'][35:]): stop(f'{token}: the mint is not made with six decimals, its creator able to mint and nobody able to freeze')
    if bytes(supply['data']) != bytes([7]) + SUPPLY.to_bytes(8, 'little') or supply['accounts'][0][0] != mint: stop(f'{token}: the whole supply is not minted, or not of this mint')
    if bytes(pool_account['data']) != bytes([7]) or pool_account['accounts'][4][0] != mint or pool_account['accounts'][0][0] != creator: stop(f"{token}: its last instruction is not the pool's, for this mint, paid for by the creator")
    if account_of_mint['accounts'][1][0] != mint or own_account['accounts'][3][0] != mint: stop(f'{token}: its instructions are not all about one mint')
    creation, deposit = shape(market, who, [GHOST, GHOST], 260000)
    if list(creation['data'][:1]) != [4] or list(deposit['data'][:2]) != [2, 18]: stop(f'{market}: it is not a creation and a deposit into the ring, in that order')
    if creation['accounts'][1][0] != creator or creation['accounts'][2][0] != mint: stop(f'{market}: the creation is not of this mint by this creator')
    place = creation['accounts'][0][0]
    door, = shape(opening, who, [GHOST], 500000)
    if list(door['data'][:1]) != [24] or door['accounts'][0][0] != place: stop(f'{opening}: it is not a market door on the market that was created')
    # What they left. The mint: nobody may mint any more, the whole supply, six decimals, nobody may freeze.
    owner, data = account(mint, f'mint of {token}')
    if owner != TOKEN or len(data) != 82 or data[:4] != bytes(4) or int.from_bytes(data[36:44], 'little') != SUPPLY or data[44] != 6 or data[45] != 1 or data[46:50] != bytes(4):
        stop(f'{token}: the mint is not final: somebody may still mint or freeze, or its supply or its decimals are other than a launch has')
    # The pool's own account for the token, which this launch created, holds the whole supply; the creator kept none.
    owner, data = account(pool_account['accounts'][5][0], f"account of the pool for the token of {token}")
    if owner != TOKEN or len(data) != 165 or data[:32] != mint or int.from_bytes(data[64:72], 'little') != SUPPLY: stop(f"{token}: the pool's own account for the token does not hold the whole supply")
    owner, data = account(supply['accounts'][1][0], f"creator's own account for the token of {token}")
    if owner != TOKEN or len(data) != 165 or data[:32] != mint or data[32:64] != creator or int.from_bytes(data[64:72], 'little') != 0: stop(f'{token}: the creator kept some of the supply')
    owner, data = account(place, f'account of the market of {market}')
    if owner != GHOST or len(data) != 1008: stop(f'{market}: the account of the market is not one of the GHOST program')
    return mint, place, pool_account['accounts'][2][0], pool_account['accounts'][3][0], pool_account['accounts'][1][0]
mint, market, counter, entry, config = a_launch('token', 'market', 'opening', 'alice')
mint2, market2, counter2, entry2, config2 = a_launch('token_of_the_second', 'market_of_the_second', 'opening_of_the_second', 'relayer')
if len({mint, mint2}) != 2 or len({market, market2}) != 2 or (counter, config) != (counter2, config2) or entry == entry2: stop('the two launches are not of two tokens at one pool')
# The pool numbered the two tokens, the first it was asked to take in after the three the ledger starts with: 5
# and 6, and the next is 7.
for which, at, number in ((mint, entry, 5), (mint2, entry2, 6)):
    owner, data = account(at, "entry of the pool for a token")
    if owner != POOL or len(data) != 48 or data[0] != 5 or data[8:40] != which or int.from_bytes(data[40:48], 'little') != number:
        stop(f"the pool's entry for a launched token does not name its mint and the number {number}")
owner, data = account(counter, "counter of the pool for its tokens")
if owner != POOL or data != bytes([6, 0, 0, 0, 0, 0, 0, 0, 7, 0, 0, 0, 0, 0, 0, 0]): stop("the pool's counter does not say that two tokens were added to the three it had numbered")
# The pool's configuration is the one the ledger started with: the run's, with its one switch on.
owner, data = account(config, "configuration of the pool")
try:
    with open(os.path.join(start, b58(config) + '.json'), encoding='utf-8') as f: was = base64.b64decode(json.load(f)['account']['data'][0])
except (OSError, ValueError, KeyError, TypeError, IndexError):
    stop("the run does not start with the configuration of the pool that the launches named")
if owner != POOL or len(was) != 166 or was[163] != 0 or data != was[:163] + bytes([1]) + was[164:]: stop("the pool's configuration is not the run's with its one switch on")
# The three public orders: each one deposit into the ring, by its maker.
for name, who in (('order_of_bob', 'bob'), ('order_of_carol', 'carol'), ('order_left_alone', 'stranger')):
    order, = shape(name, who, [GHOST], 200000)
    if list(order['data'][:2]) != [2, 18]: stop(f'{name}: it is not a deposit into the ring')
# The sale: one instruction of the GHOST program, paid for by the seller's own wallet, which signs alone. It is the
# engine's door for a wallet's own notes with a transaction of a ring behind it, and nothing else: no market is
# named. Its accounts are the pool's own for such a transaction: who pays, the tree the note is in, the pool, the
# system program, the ring's address, the tree the new notes go to, and the account in which the pool records the
# nullifier of the note that is spent. That account is the pool's now: the note is spent.
def of_own_notes(name, who, units, more):
    """One instruction of the engine for a wallet's own notes, with a transaction of a ring behind it, that its
    payer alone signs: the seven accounts of such a transaction, and `more` after them."""
    one, = shape(name, who, [GHOST], units)
    if list(one['data'][:2]) != [3, 19]: stop(f"{name}: it is not a transaction of a ring behind the engine's door for a wallet's own notes")
    named = one['accounts']
    if len(named) != 7 + more or named[0] != (wallet[who], True, True) or any(a[1] for a in named[1:7]) or [a[2] for a in named[1:7]] != [True, False, False, False, True, True]:
        stop(f'{name}: its accounts do not begin with the seven of a transaction of a ring that its payer alone signs, or it has others than it is said to have')
    if named[2][0] != POOL or named[3][0] != SYSTEM or named[1][0] != named[5][0] or market in [a[0] for a in named]:
        stop(f'{name}: it does not name the pool, the system program and one tree for what it spends and what it makes, or it names the market')
    owner, data = account(named[6][0], f'record of the nullifier of the note that {name} spent')
    if owner != POOL: stop(f"{name}: the account of the spent note's nullifier is not the pool's")
    return named
of_own_notes('sale_of_bob', 'bob', 280000, 0)
of_own_notes('sale_of_carol', 'carol', 280000, 0)
# From inside the pool: one more sale, and a purchase made of the note of lamports that sale brought. Each is the same
# instruction as a sale, with the same seven accounts: no account of lamports and no address, for nothing of either
# moves in the open.
of_own_notes('sale_again_of_bob', 'bob', 280000, 0)
of_own_notes('purchase_with_a_note_of_bob', 'bob', 280000, 0)
# Lamports that leave the pool: the same instruction with two accounts more, the pool's own account of lamports and
# the address that gets them. Nobody signs but who pays. The address is written to; where it is the payer's own, it
# is the payer's account named a second time.
def an_exit(name, who):
    named = of_own_notes(name, who, 320000, 2)
    lamports_of_the_pool, to = named[7], named[8]
    if lamports_of_the_pool[1:] != (False, True) or (to != (wallet[who], True, True) and to[1:] != (False, True)): stop(f"{name}: the pool's account of lamports and the address that gets them are not written to, or one of them signs")
    # The account the lamports leave is the address made of the pool's program and the words sol_interface: no key
    # signs for it, only that program does. The system program holds it, and it holds lamports and nothing else.
    if lamports_of_the_pool[0] != hashlib.sha256(b'sol_interface' + bytes([0, 248]) + POOL + b'ProgramDerivedAddress').digest():
        stop(f"{name}: the account the lamports leave is not the address made of the pool's program and the words sol_interface")
    owner, data = account(lamports_of_the_pool[0], "account of lamports of the pool")
    if owner != SYSTEM or data: stop(f"{name}: the pool's account of lamports is not a plain account that holds lamports and nothing else")
    return lamports_of_the_pool[0], to[0]
left_from = {name: an_exit(name, who) for name, who in EXITS}
if len({a for a, _ in left_from.values()}) != 1: stop('the lamports did not all leave one account of the pool')
# What the service did: its wallet paid for eight transactions, each one instruction of the GHOST program that
# carries its payload, and each succeeded. Seven went through the market door, on the first market: two fills, the
# payment of the creator's fees, the fills of the two sales, and, last, the fills of the sale and of the purchase
# that were made from inside the pool. The fourth of the eight went through the
# refund door: it names the mint of that market, the market's account last and for reading only, and the first slot it
# is good from. That slot is after the slot the order that was left alone landed in, by no more than the sixty
# slots the order was good for and one, and it is no later than the slot the refund itself landed in: the order's
# last slot had passed. The two openings were paid for by the creators who sent them, and each sale by its seller.
listed = call('getSignaturesForAddress', [b58(wallet['service']), {'commitment': 'confirmed', 'limit': 1000}]) or []
if len(listed) != 8 or any(x.get('err') is not None for x in listed): stop(f"the wallet of the service is named in {len(listed)} transactions, {sum(1 for x in listed if x.get('err') is not None)} of them failed; eight that succeeded are expected")
paid = 0; doors = []; refund = None
for x in reversed(listed):
    t, fee = landed(x['signature'], 'a delivery of the service'); paid += fee
    if t['payer'] != wallet['service'] or len(t['instructions']) != 1 or t['instructions'][0]['program'] != GHOST: stop('a transaction of the service is not one instruction of the GHOST program, paid for by the service')
    one = t['instructions'][0]; doors.append(one['data'][0] if one['data'] else None)
    if doors[-1] == 24:
        if one['accounts'][0][0] != market or t['units'] != 500000: stop('a market door of the service is not on the market of the first launch')
    elif doors[-1] == 25:
        if len(one['data']) <= 73 + 256 or bytes(one['data'][1:33]) != mint or one['accounts'][-1] != (market, False, False) or t['units'] != 350000:
            stop('the refund door of the service does not name the mint of the first launch and, last and for reading only, the account of its market')
        refund = (x['signature'], int(x['slot']), int.from_bytes(one['data'][33:41], 'little'))
if doors != [24, 24, 24, 25, 24, 24, 24, 24] or refund is None: stop(f'the service did not deliver through the market door three times, then through the refund door once, then through the market door four times: {doors}')
deliveries = [x['signature'] for x in reversed(listed)]
sale_signature, sale_slot = next((r[1], int(r[2])) for r in rows if r[0] == 'sale_of_bob')
fill_of_the_sale = next(int(x['slot']) for x in listed if x['signature'] == deliveries[4])
if not sale_slot < fill_of_the_sale: stop(f'the sale landed in slot {sale_slot} and the fifth delivery of the service in slot {fill_of_the_sale}: the sale was not filled after it was made')
second_sale, second_slot = next((r[1], int(r[2])) for r in rows if r[0] == 'sale_of_carol')
fill_of_the_second = next(int(x['slot']) for x in listed if x['signature'] == deliveries[5])
if not second_slot < fill_of_the_second: stop(f'the second sale landed in slot {second_slot} and the sixth delivery of the service in slot {fill_of_the_second}: it was not filled after it was made')
again_signature, again_slot = next((r[1], int(r[2])) for r in rows if r[0] == 'sale_again_of_bob')
fill_of_the_again = next(int(x['slot']) for x in listed if x['signature'] == deliveries[6])
inside_signature, inside_slot = next((r[1], int(r[2])) for r in rows if r[0] == 'purchase_with_a_note_of_bob')
fill_of_the_inside = next(int(x['slot']) for x in listed if x['signature'] == deliveries[7])
if not again_slot < fill_of_the_again < inside_slot < fill_of_the_inside:
    stop(f'the sale from inside the pool landed in slot {again_slot}, its fill in slot {fill_of_the_again}, the purchase in slot {inside_slot} and its fill in slot {fill_of_the_inside}: each was not filled after it was made, the purchase after the sale')
order_slot = int(next(r[2] for r in rows if r[0] == 'order_left_alone'))
if not order_slot < refund[2] <= order_slot + 61 or not refund[2] <= refund[1]:
    stop(f'the refund is good from slot {refund[2]} and landed in slot {refund[1]}; the order it pays back landed in slot {order_slot} and was good for sixty slots from when it was made')
# What the order held: what its maker's wallet lost by it, less the fee of its transaction.
held = call('getTransaction', [next(r[1] for r in rows if r[0] == 'order_left_alone'), {'encoding': 'base64', 'maxSupportedTransactionVersion': 1, 'commitment': 'confirmed'}])['meta']
order_amount = held['preBalances'][0] - held['postBalances'][0] - held['fee']
if order_amount != 1_000_000_000: stop(f'the order that was left alone held {order_amount} lamports, not the one SOL the test says')
# What the wallets found. The test wrote down every note a wallet read from the ledger with the pool's SDK: whose,
# of what, how much, its place in the pool's tree, its commitment, and the transaction that made it. Here the
# validator is asked for each of those transactions as it ran, and the pool's instruction in it is read by this
# gate's own reading, which shares nothing with the launchpad's: the note has to be an output of that instruction,
# at the place the pool's own event gives it.
def unb58v(text):
    n = 0
    for c in text: n = n * 58 + a.index(c)
    zeros = len(text) - len(text.lstrip('1'))
    return bytes(zeros) + (n.to_bytes((n.bit_length() + 7) // 8, 'big') if n else b'')
def transact(data, what, legs, tags):
    """The outputs of a transact of the pool, read from the data of its instruction: the commitment of each, in the
    order the pool appends them. What it moves in the open is added to `legs`: the kind of each move (1 is lamports
    out of the pool) and how much. The tag each output is published under is added to `tags`: 32 bytes, or nothing
    where the output names an account for it. Everything else is stepped over by its length, to the last byte."""
    at = [0]
    def take(n):
        if at[0] + n > len(data): stop(f'{what}: the instruction of the pool ends early')
        out = data[at[0]:at[0] + n]; at[0] += n; return out
    one = lambda: take(1)[0]
    if one() != 19: stop(f'{what}: the instruction of the pool is not a transact of a ring')
    take(8 + 33 + 16)
    for _ in range(one()):
        leg = one(); moved = int.from_bytes(take(8), 'little')
        if leg > 3: stop(f'{what}: a leg of the transact is of no kind the pool has')
        if leg >= 2: take(1)
        legs.append((leg, moved))
    for _ in range(2):
        flag = one()
        if flag > 1: stop(f'{what}: a flag of the transact is neither 0 nor 1')
        if flag: take(32)
    outputs = []
    for _ in range(one()):
        commitment = take(32); how = one()
        if how > 1: stop(f'{what}: an output names its tag in no way the pool has')
        tags.append(take(32) if how == 0 else (take(1), None)[1])
        flag = one()
        if flag > 1: stop(f'{what}: a flag of the transact is neither 0 nor 1')
        if flag: take(int.from_bytes(take(2), 'little'))
        outputs.append(commitment)
    for _ in range(one()):
        take(32); take(int.from_bytes(take(2), 'little'))
    take(32); kind = int.from_bytes(take(2), 'little')
    if kind > 8: stop(f'{what}: the transact names a kind of circuit the pool does not have')
    take(3 + (0, 0, 0, 97, 40, 40, 137, 96, 136)[kind]); take(192)
    take(33 * one()); take(4 * one())
    if at[0] != len(data): stop(f'{what}: the instruction of the pool is longer than a transact')
    return outputs
moved_in_the_open = {}; tags_of = {}
def outputs_of(signature, what):
    """The transact of the pool that a door of the engine called, and the event the pool recorded for it: the slot
    of the transaction, the commitments of the outputs, and the place of the first of them in the pool's tree."""
    got = call('getTransaction', [signature, {'encoding': 'json', 'maxSupportedTransactionVersion': 1, 'commitment': 'confirmed'}])
    if got is None or got['meta']['err'] is not None: stop(f'{what}: the validator has no such transaction that succeeded')
    keys = got['transaction']['message']['accountKeys'] + got['meta'].get('loadedAddresses', {}).get('writable', []) + got['meta'].get('loadedAddresses', {}).get('readonly', [])
    inner = [i for group in got['meta'].get('innerInstructions') or [] if group.get('index') == 0 for i in group.get('instructions') or []]
    if len(got['transaction']['message']['instructions']) != 1 or not inner: stop(f'{what}: it is not one instruction that called others')
    of_pool = [(n, i) for n, i in enumerate(inner) if keys[i['programIdIndex']] == b58(POOL)]
    if len(of_pool) != 2: stop(f'{what}: the door called the pool {len(of_pool)} times; a transact and its event are expected')
    (n, called), (m, event) = of_pool
    # The event is the pool's own: the pool called it from inside the transact, one call deeper, and nothing that
    # ran as deep as the transact stands between them.
    if called.get('stackHeight') != 2 or event.get('stackHeight') != 3 or any(i.get('stackHeight') == 2 for i in inner[n + 1:m]):
        stop(f'{what}: the event of the pool was not recorded by the transact the door called')
    data = unb58v(event['data'])
    if len(data) < 6 or data[0] != 14 or data[1] != 2: stop(f'{what}: the pool recorded no event of a transact')
    trees = int.from_bytes(data[2:6], 'little')
    if len(data) != 6 + 40 * trees + 40: stop(f'{what}: the event of the pool is not of the length of one of a transact')
    legs = []; tags = []; outputs = transact(unb58v(called['data']), what, legs, tags); moved_in_the_open[signature] = legs; tags_of[signature] = tags
    return got['slot'], outputs, int.from_bytes(data[-8:], 'little')
found = [l.split('\t') for l in found_file.read_text().splitlines() if l]
if [r[0] for r in found] != ['bob', 'carol', 'alice', 'stranger', 'bob', 'bob', 'bob', 'carol', 'bob', 'bob', 'bob', 'bob'] or any(len(r) != 8 for r in found):
    stop(f'the record of what the wallets found is not twelve notes: of the two buyers, of the creator, of the maker of the order that was left alone, three of the first seller, one of the second, and four more of the first from inside the pool: {[r[0] for r in found]}')
if [r[1] for r in found] != [b58(mint), b58(mint), '1' * 32, '1' * 32, b58(mint), '1' * 32, '1' * 32, '1' * 32, b58(mint), '1' * 32, '1' * 32, b58(mint)]: stop('the notes the wallets found are not five of the launched token and seven of lamports: after the eight of the first flows, the rest of the note that was sold from again, what that sale brought, the rest of that after the purchase, and what the purchase bought')
# Who made each: the first four deliveries of the service the first four; the seller's own transaction the rest of
# her note; the fifth delivery of the service what her sale brought; her own first taking out the rest of that;
# the sixth delivery of the service what the second sale brought. Then, from inside the pool: her second sale the
# rest of the note it was made of, the seventh delivery what that sale brought, her purchase the rest of that note
# of lamports, and the eighth delivery what the purchase bought.
first_exit = next(r[1] for r in rows if r[0] == 'exit_of_bob')
if [r[6] for r in found] != deliveries[:4] + [sale_signature, deliveries[4], first_exit, deliveries[5], again_signature, deliveries[6], inside_signature, deliveries[7]]: stop("the notes the wallets found were not made by the transactions they are said to be of: the four first deliveries of the service, the sale itself, the delivery that filled it, the first taking out, the delivery that filled the second sale, and then the sale from inside the pool, the delivery that filled it, the purchase from inside the pool and the delivery that filled it")
# The rest is what the note held less what was sold: half of it, to the unit, as the test sells. And the rest of
# what the sale brought is that less what was taken out: half of it, to the lamport.
if int(found[4][2]) != int(found[0][2]) - int(found[0][2]) // 2: stop(f'the rest of the note that was sold from is {found[4][2]}, and the note held {found[0][2]}')
if int(found[6][2]) != int(found[5][2]) - int(found[5][2]) // 2: stop(f'the rest of what the sale brought is {found[6][2]} lamports after half was taken out, and it was {found[5][2]}')
# From inside the pool: the sale was of half of what she had left, and the purchase was made of half of what that
# sale brought, each to the unit: the rest of each note is what it held less that half.
if int(found[8][2]) != int(found[4][2]) - int(found[4][2]) // 2: stop(f'the rest of the note that was sold from again is {found[8][2]}, and the note held {found[4][2]}')
if int(found[10][2]) != int(found[9][2]) - int(found[9][2]) // 2: stop(f'the rest of the note the purchase was made of is {found[10][2]} lamports, and the note held {found[9][2]}')
# What the launchpad said of each note: paid, or an order paid back. It is an order paid back exactly if the
# transaction that made it is the one that went through the refund door; and that one paid its maker all the
# order held.
if [r[7] for r in found] != ['paid', 'paid', 'paid', 'back'] + ['paid'] * 8 or [r[6] == refund[0] for r in found] != [False, False, False, True] + [False] * 8:
    stop(f"the launchpad did not say of the note the refund door made, and of no other, that it is an order paid back: {[r[7] for r in found]}")
if int(found[3][2]) != order_amount: stop(f'the order held {order_amount} lamports, and its maker was paid back {found[3][2]}')
places = []
for who, asset, amount, leaf, commitment, slot, signature, _ in found:
    at_slot, outputs, first = outputs_of(signature, f'the delivery that paid {who}')
    if str(at_slot) != slot: stop(f'the note of {who}: its transaction is in slot {at_slot}, and the wallet read {slot}')
    place = int(leaf) - first
    if not 0 <= place < len(outputs) or outputs[place].hex() != commitment:
        stop(f"the note of {who}: it is not the output of its transaction at the place the pool's event gives it")
    if int(amount) <= 0: stop(f'the note of {who}: it holds nothing')
    places.append(int(leaf))
if places != sorted(places) or len(set(places)) != 12: stop('the notes the wallets found are not twelve leaves of the tree in the order they were made')
# The sale made two notes: the order's, which is the market's, and right after it the rest, which the seller found.
# The second sale was of a whole note: it made the order's note and no other. Neither moved anything in the open.
sold_at, sold_outputs, sold_first = outputs_of(sale_signature, 'the sale')
if len(sold_outputs) != 2 or places[4] != sold_first + 1: stop('the sale did not make two notes, the second of them the rest its seller found')
second_at, second_outputs, second_first = outputs_of(second_sale, 'the second sale')
if len(second_outputs) != 1: stop(f'the second sale, of a whole note, made {len(second_outputs)} notes; the one of its order is expected')
if moved_in_the_open[sale_signature] or moved_in_the_open[second_sale]: stop('a sale moved something in the open')
# From inside the pool, each of the two made two notes: the order's, which is the market's, and right after it the
# rest, which she found. Neither moved anything in the open: not the sale, and not the purchase, whose lamports
# went from a note of hers into a note of the market's.
for what, signature, rest_at in (('the sale from inside the pool', again_signature, 8), ('the purchase from inside the pool', inside_signature, 10)):
    made_at, made, made_first = outputs_of(signature, what)
    if len(made) != 2 or places[rest_at] != made_first + 1: stop(f'{what} did not make two notes, the second of them the rest its maker found')
    if moved_in_the_open[signature]: stop(f'{what} moved something in the open')
balance = call('getBalance', [b58(wallet['service']), {'commitment': 'confirmed'}])['value']; spent = 400_000_000_000 - balance
if spent != 7 * 10_500 + 10_350 or paid != 7 * 5_500 + 5_350: stop(f'the eight deliveries cost the wallet of the service {spent} lamports, {paid} of them fees of the ledger; 83850 and 43850 are expected: 10500 a market door, 10350 the refund door')
# What the sale cost its seller: the fee of her transaction and what the pool takes for a transaction of a ring.
sale_meta = call('getTransaction', [sale_signature, {'encoding': 'base64', 'maxSupportedTransactionVersion': 1, 'commitment': 'confirmed'}])['meta']
sale_cost = sale_meta['preBalances'][0] - sale_meta['postBalances'][0]
if sale_meta['fee'] != 5_280 or sale_cost != 10_280: stop(f"the sale cost its seller {sale_cost} lamports, {sale_meta['fee']} of them the fee of the ledger; 10280 and 5280 are expected")
# The second sale cost its seller the same.
second_meta = call('getTransaction', [second_sale, {'encoding': 'base64', 'maxSupportedTransactionVersion': 1, 'commitment': 'confirmed'}])['meta']
if second_meta['fee'] != 5_280 or second_meta['preBalances'][0] - second_meta['postBalances'][0] != 10_280: stop('the second sale did not cost its seller 10280 lamports, 5280 of them the fee of the ledger')
# The sale and the purchase from inside the pool cost her the same, each, and nothing else changed hands on the
# ledger but inside the pool's own accounts: the purchase moved no lamport of the order.
for what, signature in (('the sale from inside the pool', again_signature), ('the purchase from inside the pool', inside_signature)):
    got = call('getTransaction', [signature, {'encoding': 'json', 'maxSupportedTransactionVersion': 1, 'commitment': 'confirmed'}])
    keys = got['transaction']['message']['accountKeys']; meta = got['meta']
    change = {k: post - pre for k, pre, post in zip(keys, meta['preBalances'], meta['postBalances']) if post != pre}
    tree = keys[got['transaction']['message']['instructions'][-1]['accounts'][1]]; nullifier = keys[got['transaction']['message']['instructions'][-1]['accounts'][6]]
    if meta['fee'] != 5_280 or change != {b58(wallet['bob']): -10_280, nullifier: change.get(nullifier, 0), tree: 5_000 - change.get(nullifier, 0)} or change.get(nullifier, 0) <= 5_000:
        stop(f'{what} did not cost its maker 10280 lamports and move nothing else in the open: {change}')
# The lamports that left the pool. Each of the five transactions says in the open how many leave, once, and the
# ledger moved exactly that many: out of the pool's account of lamports, and into the address the transaction
# names last. Who paid for it paid the fee of the ledger and 5000 lamports more, which went with lamports of the
# tree into the new account of the spent note's nullifier; nothing else changed hands. How many left is what the
# notes held that the wallets found: half of what the first sale brought and then the rest of it, the order that
# was paid back, the creator's fees, and all that the second sale brought. So every lamport this market paid these
# wallets in notes stands on the ledger again, in an account anybody can see.
EMPTY, OTHER, THIEF = bytes([0x60]) * 32, bytes([0x61]) * 32, bytes([0x62]) * 32
said_to_leave = {'exit_of_bob': int(found[5][2]) // 2, 'exit_whole_of_bob': int(found[6][2]), 'exit_of_the_order_paid_back': int(found[3][2]), 'exit_of_the_fees': int(found[2][2]), 'exit_of_carol': int(found[7][2])}
goes_to = {'exit_of_bob': wallet['bob'], 'exit_whole_of_bob': EMPTY, 'exit_of_the_order_paid_back': wallet['stranger'], 'exit_of_the_fees': wallet['alice'], 'exit_of_carol': wallet['carol']}
left = []; makes = {'exit_of_bob': 1, 'exit_whole_of_bob': 0, 'exit_of_the_order_paid_back': 0, 'exit_of_the_fees': 0, 'exit_of_carol': 0}
for name, who in EXITS:
    signature = next(r[1] for r in rows if r[0] == name); lamports = said_to_leave[name]; pool_account, to = left_from[name]
    if to != goes_to[name]: stop(f'{name}: the lamports do not go to the address they are said to go to')
    at_slot, outputs, first = outputs_of(signature, name)
    if moved_in_the_open[signature] != [(1, lamports)]: stop(f'{name}: it does not say once, in the open, that {lamports} lamports leave the pool: {moved_in_the_open[signature]}')
    if len(outputs) != makes[name]: stop(f'{name}: it made {len(outputs)} notes; {makes[name]} are expected')
    got = call('getTransaction', [signature, {'encoding': 'json', 'maxSupportedTransactionVersion': 1, 'commitment': 'confirmed'}])
    keys = got['transaction']['message']['accountKeys']; meta = got['meta']
    change = {k: post - pre for k, pre, post in zip(keys, meta['preBalances'], meta['postBalances']) if post != pre}
    payer = b58(wallet[who]); tree = keys[got['transaction']['message']['instructions'][-1]['accounts'][1]]; nullifier = keys[got['transaction']['message']['instructions'][-1]['accounts'][6]]
    cost = meta['fee'] + 5_000
    want = {b58(pool_account): -lamports, nullifier: change.get(nullifier, 0), tree: 5_000 - change.get(nullifier, 0)}
    if to == wallet[who]: want[payer] = lamports - cost
    else: want[payer] = -cost; want[b58(to)] = lamports
    if meta['fee'] != 5_320 or change != want or change.get(nullifier, 0) <= 5_000:
        stop(f"{name}: the ledger did not move {lamports} lamports out of the pool's account to the address, with the fee of 5320 and 5000 lamports more from who paid: {change}")
    left.append(lamports)
if sum(left) != int(found[5][2]) + int(found[3][2]) + int(found[2][2]) + int(found[7][2]): stop(f'{sum(left)} lamports left the pool, and the notes of lamports the market paid these wallets held another sum')
# The rest that the first taking out made is the note the seller found: the only note that transaction made.
exit_at, exit_outputs, exit_first = outputs_of(first_exit, 'the first taking out')
if places[6] != exit_first: stop('the first taking out did not make the rest its seller found')
# The address that held nothing holds what left for it, and the ledger names it in that one transaction.
if call('getBalance', [b58(EMPTY), {'commitment': 'confirmed'}])['value'] != said_to_leave['exit_whole_of_bob'] or len(call('getSignaturesForAddress', [b58(EMPTY), {'commitment': 'confirmed', 'limit': 1000}]) or []) != 1:
    stop('the address that held nothing does not hold exactly what left the pool for it, or the ledger names it in more than that one transaction')
# Two transactions were changed after they were proved, one to take a lamport more and one to pay another address.
# They left nothing: the two addresses they named hold nothing and the ledger names them in no transaction, and
# the wallets that sent anything are named in the transactions the record holds, and in no other, none failed.
for name, address in (('the address that was proved', OTHER), ('the address that was put in its place', THIEF)):
    if call('getBalance', [b58(address), {'commitment': 'confirmed'}])['value'] != 0 or call('getSignaturesForAddress', [b58(address), {'commitment': 'confirmed', 'limit': 1000}]):
        stop(f'{name} of a transaction that was changed holds lamports, or the ledger names it in a transaction')
histories = {}
for who, names in (('bob', ['order_of_bob', 'sale_of_bob', 'exit_of_bob', 'exit_whole_of_bob', 'sale_again_of_bob', 'purchase_with_a_note_of_bob']), ('stranger', ['order_left_alone', 'exit_of_the_order_paid_back']), ('carol', ['order_of_carol', 'sale_of_carol', 'exit_of_carol']), ('alice', ['token', 'market', 'opening', 'exit_of_the_fees'])):
    theirs = call('getSignaturesForAddress', [b58(wallet[who]), {'commitment': 'confirmed', 'limit': 1000}]) or []
    if sorted(str(x.get('signature')) for x in theirs) != sorted(next(r[1] for r in rows if r[0] == name) for name in names) or any(x.get('err') is not None for x in theirs):
        stop(f"the wallet of {who} is named in {len(theirs)} transactions of this ledger, {sum(1 for x in theirs if x.get('err') is not None)} of them failed; its {len(names)} of the record are expected, none failed, and nothing else")
    histories[who] = len(theirs)
# What became of every order. The launchpad told it from the tags the service publishes what it pays an order under,
# and wrote down for each order: what became of it, the transaction that paid it, the slot, the place of what it was
# paid in the pool's tree, and what its maker kept of it: the 25 bytes of its terms, the 99 of the address it pays,
# and the commitment of its note. Here each tag is made again, with SHA-256 and nothing of the launchpad's: over
# the service's words, the terms, the address, the commitment and one byte that counts the notes, with the first
# byte of the result set to zero. The first tag has to stand on exactly one output of the transaction that was
# named, at the place that was named, and that output is the note the order's maker found there. The second tag,
# which a purchase's change would be published under, stands nowhere: no order here got change. The transaction is
# the delivery of the service that came for that order: a fill through the market door, by the order's last slot, or
# for the order that was left alone the refund, after its last slot. The address is its maker's: her key is in it.
ORDERS = [('order_of_bob', 'bob', 0, 0), ('order_of_carol', 'carol', 1, 1), ('order_left_alone', 'stranger', 3, 3), ('sale_of_bob', 'bob', 4, 5), ('sale_of_carol', 'carol', 5, 7), ('sale_again_of_bob', 'bob', 6, 9), ('purchase_with_a_note_of_bob', 'bob', 7, 11)]
fates = [l.split('\t') for l in fates_file.read_text().splitlines() if l]
if [r[0] for r in fates] != [o[0] for o in ORDERS] or any(len(r) != 8 for r in fates):
    stop(f'the record of what became of the orders is not the seven orders of the flows in the order they were made: {[r[0] for r in fates]}')
all_tags = tags_of
for (name, who, delivery, note_found), (_, state, signature, slot, leaves, terms, pay, note) in zip(ORDERS, fates):
    try: terms, pay, note = bytes.fromhex(terms), bytes.fromhex(pay), bytes.fromhex(note)
    except ValueError: stop(f'{name}: what its maker kept of it is not written in hex')
    if (len(terms), len(pay), len(note)) != (25, 99, 32): stop(f'{name}: what its maker kept of it is not 25 bytes of terms, 99 of an address and 32 of a commitment')
    back = name == 'order_left_alone'
    if state != ('paid_back' if back else 'filled'): stop(f"{name}: the launchpad says of it: {state}; the service {'paid it back' if back else 'filled it'}")
    if signature != deliveries[delivery]: stop(f'{name}: the launchpad names another transaction than the delivery of the service that came for it')
    if (doors[delivery] == 25) != back: stop(f'{name}: the delivery that is named did not go through the door the launchpad says it went through')
    side, last_slot = terms[0], int.from_bytes(terms[9:17], 'little')
    if side != (2 if name.startswith('sale') else 1): stop(f'{name}: its terms do not say that it is a {"sale" if name.startswith("sale") else "purchase"}')
    if pay[1:33] != wallet[who]: stop(f"{name}: the address it pays does not hold its maker's key")
    made_slot = int(next(r[2] for r in rows if r[0] == name))
    at_slot, outputs, first = outputs_of(signature, f'the delivery that paid {name}')
    if str(at_slot) != slot or not made_slot < at_slot: stop(f'{name}: it landed in slot {made_slot}, and the transaction that paid it is in slot {at_slot}; the launchpad wrote down {slot}')
    if back and not at_slot > last_slot: stop(f'{name}: it was paid back in slot {at_slot}, and it could be filled until slot {last_slot}')
    if not back and not at_slot <= last_slot: stop(f'{name}: it was filled in slot {at_slot}, after its last slot {last_slot}')
    tag = [bytes([0]) + hashlib.sha256(b'GHOST V50A' + b'result tag' + terms + pay + note + bytes([j])).digest()[1:] for j in (0, 1)]
    carried = [first + i for i, published in enumerate(tags_of[signature]) if published == tag[0]]
    if len(carried) != 1 or leaves != str(carried[0]): stop(f'{name}: the tag of what it was paid, made here from what its maker kept, stands on {len(carried)} outputs of the transaction that is said to have paid it, and the launchpad wrote down the place {leaves}')
    if any(tag[1] in published for published in all_tags.values()): stop(f'{name}: a second note was paid under its tag for change, and no order here got change')
    if sum(published.count(tag[0]) for published in all_tags.values()) != 1: stop(f'{name}: its tag stands on more than one output of the transactions that were read here')
    paid_note = found[note_found]
    if paid_note[0] != who or int(paid_note[3]) != carried[0] or paid_note[6] != signature: stop(f'{name}: the output its tag stands on is not the note its maker found in that transaction')
    # An order made of a note: its note is the first output of its own transaction, the market's. (The note of a
    # public order is made by the pool from what the deposit names; the tag above holds it to that.)
    if name not in ('order_of_bob', 'order_of_carol', 'order_left_alone'):
        own_slot, own_outputs, own_first = outputs_of(next(r[1] for r in rows if r[0] == name), name)
        if not own_outputs or own_outputs[0] != note: stop(f"{name}: the commitment its maker kept is not the first note its own transaction made")
# ---- the two ways a token could leave the engine's ring: neither is on this ledger, and neither could be
# The test wrote down the instruction it handed to the node for each, and the error the node named. Each is read
# here, by the pool's layout of a ring transaction: the public transfers it names and the bodies of its outputs.
# The program of revision 7 refuses an instruction for its door for a wallet's own notes that names a public
# transfer of a token (7405), and one with an output whose body the pool counts as marked for its default ring: a
# first byte of 1, the length of what follows it in the next four, and the scheme byte 3 (7406).
def counts_as_marked(body): return len(body) >= 6 and body[0] == 1 and int.from_bytes(body[1:5], 'little') == len(body) - 5 and body[5] == 3
def at_the_door(data, what):
    if data[:2] != bytes([3, 19]): stop(f"{what}: not an instruction for the door of a wallet's own notes, with the pool's ring transaction behind it")
    at = [2 + 8 + 33 + 16]
    def take(n):
        if at[0] + n > len(data): stop(f'{what}: the instruction ends before it says what the pool reads of it')
        at[0] += n; return data[at[0] - n:at[0]]
    legs = []
    for _ in range(take(1)[0]):
        kind = take(1)[0]
        if kind not in (0, 1, 2, 3): stop(f'{what}: a public transfer of a kind the pool does not have')
        legs.append((kind, int.from_bytes(take(8), 'little'), take(1)[0] if kind >= 2 else None))
    for _ in range(2):
        flag = take(1)[0]
        if flag not in (0, 1): stop(f'{what}: something that is there or is not, and says neither')
        take(32 * flag)
    bodies = []
    for _ in range(take(1)[0]):
        take(32); way = take(1)[0]
        if way not in (0, 1): stop(f'{what}: a tag written in a way the pool does not have')
        take(32 if way == 0 else 1); flag = take(1)[0]
        if flag not in (0, 1): stop(f'{what}: an output that has a body or has none, and says neither')
        bodies.append(take(int.from_bytes(take(2), 'little')) if flag else None)
    says = 7405 if any(k >= 2 for k, _, _ in legs) else 7406 if any(b is not None and counts_as_marked(b) for b in bodies) else None
    return legs, bodies, says
kept_in = [l.split('\t') for l in refused_file.read_text().splitlines() if l]
if [r[:2] for r in kept_in] != [['token_in_the_open', '7405'], ['note_of_the_default_ring', '7406']] or any(len(r) != 5 or r[2] not in ('proved', 'not proved') for r in kept_in):
    stop(f'the record of the two ways out that were refused is not two lines, each with the error the node named: {[r[:3] for r in kept_in]}')
try:
    tried = [bytes.fromhex(r[3]) for r in kept_in]
except ValueError:
    stop('the record of the two ways out that were refused does not hold the two instructions as they were handed to the node')
legs, bodies, says = at_the_door(tried[0], 'the way out in the open')
if len(legs) != 1 or legs[0][0] != 3 or not 0 < legs[0][1] < SUPPLY or len(bodies) != 1 or bodies[0] is None or counts_as_marked(bodies[0]) or says != 7405:
    stop(f'the way out in the open: the instruction that was refused does not name one public transfer of a token out of the pool and one note that stays in the ring: {legs}')
tried_out = legs[0][1]
legs, bodies, says = at_the_door(tried[1], 'the way out to the default ring')
if legs or len(bodies) != 2 or bodies[0] is None or bodies[1] is None or not counts_as_marked(bodies[0]) or counts_as_marked(bodies[1]) or bodies[1][5] != 4 or says != 7406:
    stop("the way out to the default ring: the instruction that was refused does not name two notes and no public transfer, the first note written as a note of the pool's default ring and the second as a note of the engine's ring")
# Neither is on the ledger: the buyer's wallet is named in the transactions the record holds and in no other (that
# is held above), and of the launched token no account but the pool's holds a unit.
holders = (call('getTokenLargestAccounts', [b58(mint), {'commitment': 'confirmed'}]) or {}).get('value') or []
pool_account_of_the_token = [h for h in holders if h.get('amount') == str(SUPPLY)]
if len(pool_account_of_the_token) != 1 or len(holders) != 2 or any(h.get('amount') != '0' for h in holders if h not in pool_account_of_the_token):
    stop(f"of the launched token there are not two accounts, the pool's with the whole supply and its creator's with nothing: {[(h.get('address'), h.get('amount')) for h in holders]}")
owner, data = account(unb58(next(h['address'] for h in holders if h not in pool_account_of_the_token)), "creator's account for the launched token")
if owner != TOKEN or len(data) != 165 or data[:32] != mint or data[32:64] != wallet['alice'] or int.from_bytes(data[64:72], 'little') != 0: stop("the second account of the launched token is not its creator's, or it holds something")
owner, data = account(unb58(pool_account_of_the_token[0]['address']), "pool's account for the launched token")
if owner != TOKEN or len(data) != 165 or data[:32] != mint or int.from_bytes(data[64:72], 'little') != SUPPLY: stop("the account that holds the whole supply of the launched token is not a token account of its mint")
if call('getTokenAccountsByOwner', [b58(wallet['bob']), {'mint': b58(mint)}, {'encoding': 'base64', 'commitment': 'confirmed'}])['value']:
    stop('the first buyer has a token account for the launched token: the way out in the open made it')
print(f"GHOST V62B the two ways a token could leave the engine's ring, as the test handed them to the node: read here, the first names one public transfer of {tried_out} base units of a token out of the pool, and the program of revision 7 refuses that with 7405; the first output of the second is written as a note of the pool's default ring, and the program refuses that with 7406; the node named these errors, and the test says that the prover gave it a proof for {sum(1 for r in kept_in if r[2] == 'proved')} of the 2. Neither is on this ledger: of the launched token there are two accounts, the pool's with the whole supply and its creator's with nothing, and the first buyer has no token account for it")
print(f"GHOST V62B the validator holds the {len(rows)} transactions the flows sent, each succeeded and each is what it is said to be: the ring's two from the run; two launches, each a token in five instructions (its account, the mint, the creator's account, the whole supply, the pool's account for it), a market with its supply in two, and an opening; three public orders; two sales, each an instruction of the engine for a wallet's own notes that its seller alone signed and paid {sale_cost} lamports for, with a transaction of a ring behind it that spent one note, the first making two notes and the second, of a whole note, one; five transactions that took lamports out of the pool, each the same instruction with two accounts more, the pool's account of lamports and the address that gets them; and, from inside the pool, one more sale and a purchase made of the note of lamports that sale brought, each the same instruction as a sale, with the same seven accounts, which made two notes and moved nothing in the open. Both mints are final, the pool's own accounts hold both supplies whole, and the pool numbered the tokens 5 and 6, after the three it had. The wallet of the service paid for 8 transactions, and each succeeded: three market doors on the first market, then the refund door, for the order that was left alone, good from slot {refund[2]} and landed in slot {refund[1]}, then four market doors, in slot {fill_of_the_sale} after the first sale landed in slot {sale_slot}, in slot {fill_of_the_second} after the second landed in slot {second_slot}, in slot {fill_of_the_again} after the sale from inside the pool landed in slot {again_slot}, and in slot {fill_of_the_inside} after the purchase from inside the pool landed in slot {inside_slot}; the eight cost it {spent} lamports, the refund 10350 of them. The twelve notes the wallets found, five of the launched token and seven of lamports, are outputs of those transactions, each at the place in the pool's tree that the pool's own event gives it (leaves {', '.join(str(p) for p in places[:-1])} and {places[-1]}): read here from the validator, by this gate's own reading of the pool's instruction. The fifth is the second note the first sale made: the rest, {found[4][2]} base units of the {found[0][2]} the note held. The sixth is of the delivery that filled that sale: {found[5][2]} lamports. The seventh is the one note the first taking out made: the rest, {found[6][2]} lamports. The eighth is of the delivery that filled the second sale: {found[7][2]} lamports. The ninth is the rest of the note that was sold from again, {found[8][2]} base units; the tenth what that sale brought, {found[9][2]} lamports; the eleventh the rest of that note after the purchase that was made of half of it, {found[10][2]} lamports, which is still in the pool; the twelfth what the purchase bought, {found[11][2]} base units. The launchpad said of the fourth, and of no other, that it is an order paid back: it is the one the refund door made, and it holds the {order_amount} lamports the order held. The lamports that left: {', '.join(str(n) for n in left)}. Each transaction says its number once in the open, and the ledger moved exactly that many out of the pool's account of lamports to the address it names last: half of what the first sale brought to the seller's own wallet, the rest of it to an address that held nothing, and the order that was paid back, the creator's fees and all that the second sale brought each to the wallet that held the note. Together {sum(left)} lamports: every lamport this market paid these wallets in notes before the sale from inside the pool. Each cost who sent it 10320 lamports: 5320 for the ledger and 5000 that went, with lamports of the pool's tree, into the account of the spent note's nullifier. What became of the seven orders is what the launchpad told from their tags alone: this gate made the tag of each itself, with SHA-256, from the 25 bytes of its terms, the 99 of the address it pays and the commitment of its note, and found it on one output of the delivery of the service that came for that order, at the place of the note its maker found, and nowhere else: six fills through the market door, each by the order's last slot, and the refund of the order that was left alone, after its last slot. The ledger names the wallets of the two sellers, of the maker of the order that came back and of the creator in {histories['bob']}, {histories['carol']}, {histories['stranger']} and {histories['alice']} transactions, the ones the record holds, and none failed; the address a changed transaction was proved for and the one put in its place hold nothing and are named in none: what the node would not send left nothing here")
V62B_FLOWS
end_validator ledger-flows

# ---- what was before, on a fourth ledger: the same pool, and for the engine the program of revision 6
# The two ways a token could leave the ring are taken there by a buyer, as on the third ledger. On this engine
# nothing refuses them. Each lands, or the prover makes no proof of it: the test writes down which, and fails
# where a proof was made and the transaction then did not get through.
mkdir -p "$C/before-launch"
: > "$C/evidence/before.tsv"
start_validator ledger-before "$C/accounts-open-pool" 'these' "$B/sbf/ghost_atomic_cpi_gate.so"
(cd "$C/repo" && GHOST_ENGINE_RUN="$S" GHOST_ENGINE_BEFORE_LEDGER="$LEDGER" GHOST_ENGINE_SERVICE="$C/bin/ghost-service" GHOST_ENGINE_RELATION="$C/circuit" GHOST_ENGINE_REFUND="$C/refund" GHOST_ENGINE_BEFORE_HOME="$C/before-launch" GHOST_ENGINE_PROVER="$PROVER_URL" GHOST_ENGINE_BEFORE_RECORD="$C/evidence/before.tsv" NO_PROXY=127.0.0.1,localhost no_proxy=127.0.0.1,localhost "${VITEST[@]}" --reporter=verbose --reporter=json --outputFile.json="$C/evidence/tests-of-what-was-before.json" tests/ghost-engine-before.test.ts) > "$C/evidence/tests-of-what-was-before.txt" 2>&1 || {
  show "$C/evidence/tests-of-what-was-before.txt" ' × |FAIL|Error'
  if plain "$C/evidence/tests-of-what-was-before.txt" | grep -q 'its proof was made, and it did not get through'; then
    echo '--- the way out whose proof was made and that did not get through, in full:' >&2
    plain "$C/evidence/tests-of-what-was-before.txt" | grep -m 1 'its proof was made, and it did not get through' | cut -c1-1600 >&2 || true
    echo 'On this ledger the engine is the program of revision 6, which hands such a transaction to the pool as it is. Your prover made a proof of it, and the node or the ledger then did not take it: the line above says what was said. That is a finding about what the released pool takes, and it changes nothing of what revision 7 refuses. Keep the candidate and paste the line back.' >&2
  fi
  if [[ -s "$C/before-launch/service.stderr.txt" ]]; then echo '--- the last lines the service said:' >&2; tail -n 8 "$C/before-launch/service.stderr.txt" >&2; fi
  stop "the test of what was before did not go as it should on the fourth ledger (evidence/tests-of-what-was-before.txt has all of it)"
}
stop_service
OF_BEFORE=(
'tests/ghost-engine-before.test.ts > what the engine let through before its revision 7: a token leaving its ring, on a ledger > stands on a ledger whose engine is the program of revision 6, with the service beside it and this site in front'
'tests/ghost-engine-before.test.ts > what the engine let through before its revision 7: a token leaving its ring, on a ledger > launches a token and fills a purchase, as on the ledger of the launch: the buyer holds a note of the token in the engine'\''s ring, and every unit of the token is in the pool'\''s account'
'tests/ghost-engine-before.test.ts > what the engine let through before its revision 7: a token leaving its ring, on a ledger > in the open: half of what she bought is paid to her own token account, by one transaction of her own note'
'tests/ghost-engine-before.test.ts > what the engine let through before its revision 7: a token leaving its ring, on a ledger > without anything in the open: half of what she has left becomes a note of the pool'\''s default ring, for another wallet, which reads it'
)
report_says "$C/evidence/tests-of-what-was-before.json" "$C/repo" 1 4 "${OF_BEFORE[@]}" || stop 'the test of what was before: the report of the test runner does not say what this gate needs. The line above says what is missing.'
plain "$C/evidence/tests-of-what-was-before.txt" | grep -E '^before: ' > "$C/evidence/counted-of-what-was-before.txt" || stop 'the test of what was before did not say what came of the two ways'
sed 's/^/GHOST V62B /' "$C/evidence/counted-of-what-was-before.txt"
[[ $(wc -l < "$C/evidence/before.tsv") == 2 ]] || stop 'the test of what was before did not write down what came of the two ways'
proofs_of before-launch '1 1 0 0' 'one opening and one fill, on the fourth ledger'
# The gate asks the validator itself: which program the engine of this ledger is, and for each way that landed
# its transaction, its instruction as the pool lays one out, and where the tokens are.
py - "$LEDGER" "$C/evidence/before.tsv" "$B/sbf/ghost_atomic_cpi_gate.so" "$S/sbf/ghost_atomic_cpi_gate.so" "$S/fixtures/roles.txt" <<'V62B_BEFORE' || stop 'what the validator of the fourth ledger holds is not what the test of what was before is said to have done. The line above says what is not.'
import base64, hashlib, json, sys, urllib.request
from pathlib import Path
# The ledger with the engine as it was before revision 7: what this gate reads there itself. The engine's program on
# it is the file the gate was told is revision 6, and not the run's. Of each of the two ways a token could leave
# the engine's ring, the test wrote down what came of it. For one that landed, the validator is asked for the
# transaction: it did not fail; its instruction for the engine's door is read here, by the pool's layout, and it is
# one that the program of revision 7 refuses, with the error this reading names; and the tokens are where the way
# leads. For one the prover made no proof of, the record keeps what the prover said, and nothing was sent.
url, record, before_file, after_file, roles_file = sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3]), Path(sys.argv[4]), Path(sys.argv[5])
def stop(why):
    print(f'GHOST V62B the ledger before: {why}', file=sys.stderr); sys.exit(1)
direct = urllib.request.build_opener(urllib.request.ProxyHandler({}))
def call(method, params):
    request = urllib.request.Request(url, json.dumps({'jsonrpc': '2.0', 'id': 1, 'method': method, 'params': params}).encode(), {'content-type': 'application/json'})
    try:
        with direct.open(request, timeout=30) as answer:
            got = json.load(answer)
    except (OSError, ValueError) as e:
        stop(f'{method}: the validator did not answer: {e}')
    if 'error' in got: stop(f"{method}: {got['error']}")
    return got.get('result')
def read(t, what):
    """A transaction of version 1 with one signer, as it is sent: who pays, what it offers and asks for, and its
    instructions in their order, each with its program, its accounts, each account with what the transaction
    lets be done to it, and its data. After the addresses come the headers of all instructions, four bytes each,
    and then what each instruction holds."""
    if len(t) < 42 + 64 or t[0] != 0x81: stop(f'{what}: not a transaction of version 1')
    signers, signers_only_read, only_read, count, n = t[1], t[2], t[3], t[40], t[41]
    if (signers, signers_only_read) != (1, 0) or int.from_bytes(t[4:8], 'little') != 0b1111 or count < 1:
        stop(f'{what}: not one signer who pays, at least one instruction and the three values a header of this engine configures')
    at = 42; keys = [t[at + 32 * i:at + 32 * i + 32] for i in range(n)]; at += 32 * n
    if at + 16 + 4 * count + 64 > len(t): stop(f'{what}: too short')
    offered = int.from_bytes(t[at:at + 8], 'little'); units = int.from_bytes(t[at + 8:at + 12], 'little'); loaded = int.from_bytes(t[at + 12:at + 16], 'little'); at += 16
    heads = [(t[at + 4 * i], t[at + 4 * i + 1], int.from_bytes(t[at + 4 * i + 2:at + 4 * i + 4], 'little')) for i in range(count)]; at += 4 * count
    may = lambda i: (i < signers, i < signers - signers_only_read or signers <= i < n - only_read)
    instructions = []
    for program, accounts, size in heads:
        if at + accounts + size + 64 > len(t): stop(f'{what}: its length is not what its headers say')
        places = list(t[at:at + accounts]); data = t[at + accounts:at + accounts + size]; at += accounts + size
        if max(places + [program]) >= n: stop(f'{what}: it names an address it does not carry')
        instructions.append(dict(program=keys[program], accounts=[(keys[i],) + may(i) for i in places], data=data))
    if at + 64 != len(t): stop(f'{what}: its length is not what its headers say')
    return dict(payer=keys[0], offered=offered, units=units, loaded=loaded, instructions=instructions, keys=keys)
a = '123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz'
def b58(raw):
    n = int.from_bytes(raw, 'big'); m = ''
    while n: n, d = divmod(n, 58); m = a[d] + m
    return '1' * (len(raw) - len(raw.lstrip(b'\x00'))) + m
def unb58(text):
    n = 0
    for c in text: n = n * 58 + a.index(c)
    return n.to_bytes(32, 'big')
wallet = {l.split()[0]: bytes.fromhex(l.split()[1]) for l in roles_file.read_text().splitlines() if l.strip()}
for who in ('bob', 'carol'):
    if len(wallet.get(who, b'')) != 32: stop(f'the run does not name the wallet of {who}')
GHOST = bytes([84]) * 32; POOL = unb58('ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW'); TOKEN = unb58('TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA')
ASSOCIATED = unb58('ATokenGPvbdGVxr1b2hvZbsiqW5xWH25efTNsLJA8knL'); LOADER = unb58('BPFLoaderUpgradeab1e11111111111111111111111'); SUPPLY = 1_000_000_000_000_000
TOKEN_IN_THE_OPEN = 7405; NOTE_OF_THE_DEFAULT_RING = 7406
def account(address, what):
    got = call('getAccountInfo', [b58(address), {'encoding': 'base64', 'commitment': 'confirmed'}])
    if got is None or got.get('value') is None: stop(f'the ledger has no {what}')
    return unb58(got['value']['owner']), base64.b64decode(got['value']['data'][0])
# ---- the engine's program on this ledger
before, after = before_file.read_bytes(), after_file.read_bytes()
if before == after: stop('the program file of revision 6 and the program file of the run are one file')
owner, program = account(GHOST, 'engine program')
if owner != LOADER or len(program) != 36 or program[:4] != bytes([2, 0, 0, 0]): stop('the engine program is not a program of the loader that keeps a program in an account of its own')
owner, held = account(program[4:], 'account that holds the engine program')
if owner != LOADER or held[:4] != bytes([3, 0, 0, 0]) or len(held) < 45: stop('the account that holds the engine program is not one of that loader')
if held[45:] == after: stop('the engine program of this ledger is the program of the run, revision 7: nothing of what was before can be seen on it')
if held[45:] != before: stop('the engine program of this ledger is not the file of revision 6 this gate was given')
# ---- the pool's layout of an instruction for the engine's door for a wallet's own notes, read here
def counts_as_marked(body): return len(body) >= 6 and body[0] == 1 and int.from_bytes(body[1:5], 'little') == len(body) - 5 and body[5] == 3
def at_the_door(data, what):
    """The public transfers an instruction names, the bodies of its outputs, and what the program of revision 7
    says of it: the error it refuses it with, or nothing."""
    if data[:2] != bytes([3, 19]): stop(f'{what}: not an instruction for the door of a wallet\'s own notes, with the pool\'s ring transaction behind it')
    at = [2 + 8 + 33 + 16]
    def take(n):
        if at[0] + n > len(data): stop(f'{what}: the instruction ends before it says what the pool reads of it')
        at[0] += n; return data[at[0] - n:at[0]]
    legs = []
    for _ in range(take(1)[0]):
        kind = take(1)[0]
        if kind not in (0, 1, 2, 3): stop(f'{what}: a public transfer of a kind the pool does not have')
        legs.append((kind, int.from_bytes(take(8), 'little'), take(1)[0] if kind >= 2 else None))
    for _ in range(2):
        flag = take(1)[0]
        if flag not in (0, 1): stop(f'{what}: something that is there or is not, and says neither')
        take(32 * flag)
    bodies = []
    for _ in range(take(1)[0]):
        take(32); way = take(1)[0]
        if way not in (0, 1): stop(f'{what}: a tag written in a way the pool does not have')
        take(32 if way == 0 else 1); flag = take(1)[0]
        if flag not in (0, 1): stop(f'{what}: an output that has a body or has none, and says neither')
        bodies.append(take(int.from_bytes(take(2), 'little')) if flag else None)
    says = TOKEN_IN_THE_OPEN if any(k >= 2 for k, _, _ in legs) else NOTE_OF_THE_DEFAULT_RING if any(b is not None and counts_as_marked(b) for b in bodies) else None
    return legs, bodies, says
def landed(signature, what, slot):
    got = call('getTransaction', [signature, {'encoding': 'base64', 'maxSupportedTransactionVersion': 1, 'commitment': 'confirmed'}])
    if got is None: stop(f'{what}: the validator has no transaction {signature}')
    if got['meta']['err'] is not None: stop(f"{what}: it failed on the ledger: {got['meta']['err']}")
    if str(got['slot']) != slot: stop(f"{what}: it is in slot {got['slot']}, and the test wrote down {slot}")
    t = read(base64.b64decode(got['transaction'][0]), what)
    if t['payer'] != wallet['bob']: stop(f'{what}: it was not paid for by the wallet of bob')
    doors = [i for i in t['instructions'] if i['program'] == GHOST]
    if len(doors) != 1 or t['instructions'][-1] is not doors[0]: stop(f'{what}: its last instruction, and no other, is for the engine')
    tokens = lambda which: {keys_of(t)[x['accountIndex']]: (int(x['uiTokenAmount']['amount']), unb58(x['mint']), unb58(x['owner'])) for x in got['meta'].get(which) or []}
    return t, doors[0], tokens('preTokenBalances'), tokens('postTokenBalances')
def keys_of(t):
    """The addresses of a transaction in their order, as the validator numbers the accounts whose tokens it lists."""
    return t['keys']
rows = [l.split('\t') for l in record.read_text().splitlines() if l]
if [r[0] for r in rows] != ['in_the_open', 'to_the_default_ring'] or any(r[1] not in ('landed', 'not proved') for r in rows) or any(len(r) != (7 if r[1] == 'landed' else 3) for r in rows):
    stop(f'the record of what came of the two ways is not two lines, each of one that landed or of one the prover made no proof of: {[r[:2] for r in rows]}')
out = 0; said = []
# ---- in the open
r = rows[0]
if r[1] == 'landed':
    _, _, signature, slot, amount, hers, vault = r; amount = int(amount)
    t, door, pre, post = landed(signature, 'the way out in the open', slot)
    legs, bodies, says = at_the_door(door['data'], 'the way out in the open')
    if [(k, n) for k, n, _ in legs] != [(3, amount)] or any(b is None or counts_as_marked(b) for b in bodies) or len(bodies) != 1 or says != TOKEN_IN_THE_OPEN:
        stop(f'the way out in the open: its instruction does not name one public transfer of {amount} units of a token out of the pool, and one note that stays in the ring: {legs}')
    if len(t['instructions']) != 2 or t['instructions'][0]['program'] != ASSOCIATED: stop('the way out in the open: not two instructions, the first of which makes a token account')
    if 0 < amount < SUPPLY and len(post) == 2 and len(pre) == 1 and unb58(vault) in pre and unb58(hers) in post and unb58(vault) in post:
        mint = pre[unb58(vault)][1]
        ok = pre[unb58(vault)][0] == SUPPLY and post[unb58(vault)] == (SUPPLY - amount, mint, pre[unb58(vault)][2]) and post[unb58(hers)] == (amount, mint, wallet['bob'])
    else: ok = False
    if not ok: stop(f'the way out in the open: the tokens are not where it leads: before {sorted(v[0] for v in pre.values())}, after {sorted(v[0] for v in post.values())}')
    owner, data = account(unb58(hers), 'token account of the buyer')
    if owner != TOKEN or len(data) != 165 or data[:32] != mint or data[32:64] != wallet['bob'] or int.from_bytes(data[64:72], 'little') != amount:
        stop('the way out in the open: the token account of the buyer does not hold what left the pool')
    owner, data = account(unb58(vault), "pool's account for the token")
    if owner != TOKEN or len(data) != 165 or data[:32] != mint or int.from_bytes(data[64:72], 'little') != SUPPLY - amount:
        stop("the way out in the open: the pool's account for the token does not hold the supply less what left")
    out = amount
    said.append(f"in the open it landed (slot {slot}): {amount} base units went from the pool's account for the token to an ordinary token account of the buyer's wallet, where anybody's token is; read here, its instruction names one public transfer of a token out of the pool, which the program of revision 7 refuses with {says}")
else:
    said.append(f"in the open: the prover made no proof of it, and nothing was sent ({r[2][:300]})")
# ---- without anything in the open
r = rows[1]
if r[1] == 'landed':
    _, _, signature, slot, amount, leaf, vault = r; amount = int(amount)
    t, door, pre, post = landed(signature, 'the way out to the default ring', slot)
    legs, bodies, says = at_the_door(door['data'], 'the way out to the default ring')
    if legs or len(bodies) != 2 or bodies[0] is None or bodies[1] is None or not counts_as_marked(bodies[0]) or counts_as_marked(bodies[1]) or bodies[1][5] != 4 or says != NOTE_OF_THE_DEFAULT_RING:
        stop('the way out to the default ring: its instruction does not name two notes and no public transfer, the first note written as a note of the pool\'s default ring and the second as a note of the engine\'s ring')
    if len(t['instructions']) != 1: stop('the way out to the default ring: not one instruction')
    if pre or post: stop('the way out to the default ring: a token moved on the ledger, and nothing was to move in the open')
    if not leaf.isdigit() or amount <= 0: stop('the way out to the default ring: the record does not say where the note is, or how much it holds')
    owner, data = account(unb58(vault), "pool's account for the token")
    if owner != TOKEN or len(data) != 165 or int.from_bytes(data[64:72], 'little') != SUPPLY - out:
        stop("the way out to the default ring: the pool's account for the token does not hold what it held before it")
    said.append(f"with nothing in the open it landed (slot {slot}): {amount} base units became a note that names no ring, at place {leaf} of the pool's tree, which another wallet read; no token moved on the ledger; read here, the first output of its instruction is written as a note of the pool's default ring, which the program of revision 7 refuses with {says}")
else:
    said.append(f"with nothing in the open: the prover made no proof of it, and nothing was sent ({r[2][:300]})")
# The buyer's wallet paid for its purchase and for each way that landed, and for nothing else: a way of which the
# record says that nothing was sent left nothing on this ledger.
theirs = call('getSignaturesForAddress', [b58(wallet['bob']), {'commitment': 'confirmed', 'limit': 1000}]) or []
if len(theirs) != 1 + sum(1 for r in rows if r[1] == 'landed') or any(x.get('err') is not None for x in theirs):
    stop(f"the ledger names the wallet of the buyer in {len(theirs)} transactions, {sum(1 for x in theirs if x.get('err') is not None)} of them failed: not its purchase and the ways that landed, and nothing else")
if {x.get('signature') for x in theirs} >= {r[2] for r in rows if r[1] == 'landed'}: pass
else: stop('a way that is said to have landed is not among the transactions the ledger names the wallet of the buyer in')
print(f"GHOST V62B the ledger before: its engine is the program of revision 6 ({hashlib.sha256(before).hexdigest()[:16]}, {len(before)} bytes), not the run's ({hashlib.sha256(after).hexdigest()[:16]}); {sum(1 for r in rows if r[1] == 'landed')} of the 2 ways a token could leave the engine's ring landed on it")
for line in said: print(f'GHOST V62B the ledger before: {line}')
V62B_BEFORE
LANDED_BEFORE=$(grep -c $'\tlanded\t' "$C/evidence/before.tsv" || true)
end_validator ledger-before

# ---- the launchpad's whole test suite, and its web build
(cd "$C/repo" && env -u GHOST_ENGINE_RUN "${VITEST[@]}" --reporter=default --reporter=json --outputFile.json="$C/evidence/tests-whole-suite.json") > "$C/evidence/tests-whole-suite.txt" 2>&1 || { show "$C/evidence/tests-whole-suite.txt" ' × |FAIL'; stop "a test of the launchpad's own suite failed with the new files in place (see evidence/tests-whole-suite.txt: if it fails in your repository without them too, it is not this gate's)"; }
py - "$C/evidence/tests-whole-suite.json" <<'V62B_WHOLE' || stop "the launchpad's whole suite: the report of the test runner does not say that it passed. The line above says what is missing."
import json, sys
try:
    r = json.load(open(sys.argv[1], encoding='utf-8'))
except (OSError, ValueError) as e:
    print(f'GHOST V62B the report of the test runner could not be read: {e}', file=sys.stderr); sys.exit(1)
files = r.get('testResults') or []; states = [a.get('status') for f in files for a in f.get('assertionResults') or []]
bad = [f.get('name') for f in files if f.get('status') not in ('passed', 'skipped', 'pending')]
if not states or bad or 'failed' in states or r.get('success') is not True:
    print(f'GHOST V62B the report of the test runner: {len(files)} test files, {states.count("failed")} tests failed, files that did not pass: {bad[:5]}', file=sys.stderr); sys.exit(1)
print(f'GHOST V62B the whole suite of the launchpad: {len(files)} test files, {states.count("passed")} tests passed, {len(states) - states.count("passed")} skipped, none failed')
V62B_WHOLE
(cd "$C/repo" && npx --no-install vite build --config web/vite.config.ts) > "$C/evidence/web-build.txt" 2>&1 || { tail -n 20 "$C/evidence/web-build.txt" >&2; stop 'the web build failed'; }
[[ -s "$C/repo/web/dist/ghost-engine.html" ]] || stop 'the web build has no page ghost-engine.html'
find "$C/repo/web/dist" -maxdepth 0 -exec rm -rf {} +
say 'the web build has the new page (the build output was removed again)'

# ---- the patch: everything this gate added and changed, against the repository as it was copied
mkdir -p "$C/before"
(cd "$R" && tar cf - server/src/index.ts web/vite.config.ts) | (cd "$C/before" && tar xf -) || stop 'the files this gate changes could not be read from the repository'
(cd "$C" && { for name in server/src/index.ts web/vite.config.ts; do diff -u --label "a/$name" --label "b/$name" "before/$name" "repo/$name" || true; done; for name in shared/src/ghost-engine/profile.ts shared/src/ghost-engine/doors.ts shared/src/ghost-engine/order.ts shared/src/ghost-engine/instructions.ts shared/src/ghost-engine/draw.ts shared/src/ghost-engine/index.ts server/src/ghost-engine.ts web/ghost-engine.html web/src/ghost-engine.ts web/src/ghost-engine.css web/src/pages/ghost-engine.ts docs/GHOST_ENGINE.md tests/ghost-engine-run.ts tests/ghost-engine-profile.test.ts tests/ghost-engine-doors.test.ts tests/ghost-engine-order.test.ts tests/ghost-engine-http.test.ts tests/ghost-engine-web.test.ts tests/ghost-engine-instructions.test.ts tests/ghost-engine-ledger.test.ts tests/ghost-engine-service.test.ts shared/src/ghost-engine/mint.ts shared/src/ghost-engine/site.ts shared/src/ghost-engine/flows.ts web/src/ghost-engine-wallet.ts tests/ghost-engine-pool.ts tests/ghost-engine-stand.ts tests/ghost-engine-mint.test.ts tests/ghost-engine-flows.test.ts tests/ghost-engine-launch.test.ts shared/src/ghost-engine/notes.ts tests/ghost-engine-notes.test.ts shared/src/ghost-engine/spend.ts tests/ghost-engine-tree.ts tests/ghost-engine-spend.test.ts shared/src/ghost-engine/fate.ts tests/ghost-engine-exits.ts tests/ghost-engine-exits.test.ts tests/ghost-engine-before.test.ts; do diff -u --label /dev/null --label "b/$name" /dev/null "repo/$name" || true; done; }) > "$C/ghost-engine-v62b.patch"
[[ $(grep -c '^+++ b/' "$C/ghost-engine-v62b.patch") == 41 ]] || stop 'the patch does not hold every file this gate added or changed'
# The patch applies to the repository as it is: tried on a second copy, never on the repository.
mkdir "$C/try"; (cd "$R" && tar cf - --exclude=./node_modules --exclude=./.git --exclude=./build --exclude=./web/dist --exclude='./.env*' .) | (cd "$C/try" && tar xf -) || stop 'the repository could not be copied a second time'
(cd "$C/try" && patch -p1 --quiet < "$C/ghost-engine-v62b.patch") || stop 'the patch does not apply to a fresh copy of the repository'
for name in shared/src/ghost-engine/profile.ts shared/src/ghost-engine/doors.ts shared/src/ghost-engine/order.ts shared/src/ghost-engine/instructions.ts shared/src/ghost-engine/draw.ts shared/src/ghost-engine/index.ts server/src/ghost-engine.ts web/ghost-engine.html web/src/ghost-engine.ts web/src/ghost-engine.css web/src/pages/ghost-engine.ts docs/GHOST_ENGINE.md tests/ghost-engine-run.ts tests/ghost-engine-profile.test.ts tests/ghost-engine-doors.test.ts tests/ghost-engine-order.test.ts tests/ghost-engine-http.test.ts tests/ghost-engine-web.test.ts tests/ghost-engine-instructions.test.ts tests/ghost-engine-ledger.test.ts tests/ghost-engine-service.test.ts shared/src/ghost-engine/mint.ts shared/src/ghost-engine/site.ts shared/src/ghost-engine/flows.ts web/src/ghost-engine-wallet.ts tests/ghost-engine-pool.ts tests/ghost-engine-stand.ts tests/ghost-engine-mint.test.ts tests/ghost-engine-flows.test.ts tests/ghost-engine-launch.test.ts shared/src/ghost-engine/notes.ts tests/ghost-engine-notes.test.ts shared/src/ghost-engine/spend.ts tests/ghost-engine-tree.ts tests/ghost-engine-spend.test.ts shared/src/ghost-engine/fate.ts tests/ghost-engine-exits.ts tests/ghost-engine-exits.test.ts tests/ghost-engine-before.test.ts server/src/index.ts web/vite.config.ts; do cmp -s "$C/try/$name" "$C/repo/$name" || stop "the patch does not give $name as it was tested"; done
find "$C/try" "$C/before" -maxdepth 0 -exec rm -rf {} +
AFTER=$(fingerprint)
[[ "$BEFORE" == "$AFTER" ]] || stop 'the repository changed while the gate ran'
find "$C/repo/node_modules" -maxdepth 0 -exec rm -rf {} +
printf '%s\n' "$W" "$S" "$R" > "$C/evidence/paths.txt"
(cd "$C" && find . -type f ! -path './evidence/v62b-results.sha256' -print0 | sort -z | xargs -0 sha256sum) > "$C/evidence/v62b-results.sha256"
say "the patch holds 41 files and applies to a fresh copy of the repository; the repository itself was not touched; node_modules was removed from the candidate"
printf 'GHOST V62B THE TOKENS OF A LAUNCH STAY IN THE POOL PASSED -- ON A LOCAL VALIDATOR WITH TEST KEYS. NOTHING WAS DEPLOYED.\n'
printf 'On the engine of V62A every flow of V61B ran as it did, the five takings out of lamports among them. The two ways a token could leave your ring were stated and signed as a wallet would with the SDK of the pool, and your program failed both when the node tried them: 0x1ced in the open, 0x1cee for a note of the default ring. On the ledger whose engine is the program of revision 6, %s of the 2 landed; the lines above that begin with "the ledger before" say which, and what the prover said of one it made no proof of.\n' "$LANDED_BEFORE"
printf 'Read %s/STAYS-IN.md: section 2 says what was added, section 3 what the run shows, section 4 what it does not show, section 5 what is not built, section 6 what is yours to decide.\n' "$C"
printf 'The patch is %s/ghost-engine-v62b.patch. To put it into your repository, when you have read it:  cd %s && patch -p1 < %s/ghost-engine-v62b.patch\n' "$C" "$R" "$C"
printf 'The independent audit, the ceremony and a rehearsal on a real network remain OPEN. Never deploy.\n'
