#!/usr/bin/env bash
# GHOST V56A: THE LAUNCHPAD AND THE SERVICE, TOGETHER ON A LEDGER. LOCAL TEST ONLY. Nothing is deployed, and no key of yours is used.
#
# What this gate does. It takes a copy of the launchpad's repository, never the repository itself, and adds to
# the copy everything V55B added, and with it what a creator and a trader need to go the whole public way of a
# market: the two instructions of a creation from what a creator decides and draws, and what a wallet draws at
# random. Then it runs everything V55B ran, and after it something new:
#   - it builds the engine's service from the sources of the run V54B left on this machine;
#   - it starts the validator that run was made on, anew, and the service beside it, as a process of its own that
#     reads that ledger, with the launchpad's own server routes in front of the service's door;
#   - the launchpad's code creates a market the run does not have, with a fee the run did not give it and with
#     what it draws itself, and deposits its supply; asks the launchpad's routes for the opening, which the
#     service makes, and sends it as the creator; asks them what a purchase would get, and makes two public
#     orders; the service fills both, with its proofs; the creator asks for her share of the fees, and the
#     service pays it;
#   - what the service shows of the market after each fill, in steps and rounded, is held against the
#     launchpad's own arithmetic: the price is where the launch profile says that purchase moves it;
#   - then the gate looks for itself: the circuit tool verifies again every application proof the service made,
#     and the validator is asked for every transaction the launchpad's code sent and for every transaction the
#     service's wallet paid for.
# On your machine the pool program is the released one and the service proves with your local prover, as in the
# run of V54B. The launchpad's code makes no proof here: the service makes them all.
# What it leaves: the copy, the logs, the service's work folder, and one patch file with everything it added and
# changed. That patch holds all of V55B's and takes its place. The gate changes nothing outside its own new
# folder and the build cache of the workspace: both ledgers are in that folder, and the validator and the
# service are stopped when the gate ends, however it ends.
#
# What it needs: what V55B needed (Node.js 22.13 or newer with npm; the launchpad's packages; the pinned Agave
# 4.3.2 solana-test-validator the run V54B was made on), and what the engine gate V54B needed to build and run
# the service: cargo and rustup with the toolchain 1.98.1, the workspace's own cargo folder, and the local
# shielded pool prover running on 127.0.0.1:3001 with the four ring proving keys. This gate starts no prover and
# downloads no key.
#
# What it does not show, and what is not built: see TOGETHER.md in the candidate, sections 4 and 5.
#
# Usage:  bash ghost-launchpad-v56a-together.sh <workspace> <passed V54B candidate> <launchpad repository>
set -euo pipefail
export LC_ALL=C
say(){ printf 'GHOST V56A %s\n' "$*"; }
stop(){ printf 'V56A stopped: %s\n' "$*" >&2; exit 1; }
# No step of this gate may end it without saying why. One that does is named here, with its line.
trap 'printf "V56A stopped: a step of the gate failed and did not say why (line %s: %s). Paste this line back.\n" "$LINENO" "${BASH_COMMAND:0:200}" >&2' ERR
[[ $# == 3 ]] || { printf 'Arguments must be: <workspace> <passed V54B candidate> <launchpad repository>\n' >&2; exit 2; }
[[ -d "$1" && -d "$2" && -d "$3" ]] || stop 'the workspace, the V54B candidate and the launchpad repository must be folders that exist'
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
  for ledger in ledger ledger-service; do
    if [[ -n "$C" && -d "$C/$ledger" ]]; then find "$C/$ledger" -mindepth 1 -maxdepth 1 ! -name genesis.bin -exec rm -rf {} + 2>/dev/null || true; fi
  done
  if [[ -n "$C" && -d "$C/home" ]]; then find "$C/home" -maxdepth 0 -exec rm -rf {} + 2>/dev/null || true; fi
}
trap leave EXIT
trap 'printf "V56A stopped: it was told to end\n" >&2; exit 130' INT TERM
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
py - <<'V56A_PROVER' || stop 'the local prover is not ready for this gate: the line above says why. Nothing was made.'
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
print('GHOST V56A the prover lists the four ring proving keys with the pinned digests')
V56A_PROVER

# ---- the run of the engine: a candidate the gate V54B sealed, and that still is as it was sealed
[[ "$(basename "$S")" == suite-v54b.* ]] || stop "the second argument is not a candidate of the gate V54B (suite-v54b.*): $S"
[[ -s "$S/evidence/v54b-results.sha256" && -s "$S/evidence/gate-status.json" ]] || stop "the V54B candidate has no seal: that gate did not pass there"
(cd "$S" && sha256sum --quiet -c evidence/v54b-results.sha256) || stop 'the V54B candidate is not as its gate sealed it'
py -c "import json,sys;s=json.load(open(sys.argv[1]));sys.exit(0 if s.get('suite_revision')=='V54B' and s.get('the_suite')=='PASSED_LOCAL_VALIDATOR_SEEDED_KEYS' else 1)" "$S/evidence/gate-status.json" || stop 'the V54B candidate does not say that the suite passed'
say "the run of the engine: $S ($(wc -l < "$S/evidence/v54b-results.sha256") sealed files, as sealed)"

# ---- the launchpad's repository: read, never written to
[[ -s "$R/package.json" && -s "$R/package-lock.json" && -d "$R/shared/src" && -s "$R/server/src/index.ts" && -s "$R/web/vite.config.ts" && -s "$R/tsconfig.node.json" && -s "$R/web/tsconfig.json" ]] || stop "the third argument is not the launchpad's repository: $R"
py -c "import json,sys;p=json.load(open(sys.argv[1]));sys.exit(0 if p.get('name')=='privacycash-fun' and p.get('dependencies',{}).get('@heliuslabs/spr')=='0.9.0-alpha' else 1)" "$R/package.json" || stop "the repository is not privacycash-fun with @heliuslabs/spr pinned to 0.9.0-alpha: this gate was written against that"
case "$R/" in "$W"/*) stop 'the launchpad repository must not be inside the workspace';; esac
for name in shared/src/ghost-engine/profile.ts shared/src/ghost-engine/doors.ts shared/src/ghost-engine/order.ts shared/src/ghost-engine/instructions.ts shared/src/ghost-engine/draw.ts shared/src/ghost-engine/index.ts server/src/ghost-engine.ts web/ghost-engine.html web/src/ghost-engine.ts web/src/ghost-engine.css web/src/pages/ghost-engine.ts docs/GHOST_ENGINE.md tests/ghost-engine-run.ts tests/ghost-engine-profile.test.ts tests/ghost-engine-doors.test.ts tests/ghost-engine-order.test.ts tests/ghost-engine-http.test.ts tests/ghost-engine-web.test.ts tests/ghost-engine-instructions.test.ts tests/ghost-engine-ledger.test.ts tests/ghost-engine-service.test.ts; do [[ ! -e "$R/$name" ]] || stop "the repository already has $name: this gate adds it, and does not overwrite"; done
fingerprint(){ (cd "$R" && { find shared server web tests docs -path web/dist -prune -o -type f -print0 2>/dev/null; printf '%s\0' package.json package-lock.json; } | sort -z | xargs -0 sha256sum | sha256sum | cut -c1-64); }
BEFORE=$(fingerprint)

C=$(mktemp -d "$W/launchpad-v56a.XXXXXX"); mkdir -p "$C/evidence" "$C/repo"
say "candidate: $C"
# The copy: everything but what is installed, built or secret. No .env file is ever read or copied.
(cd "$R" && tar cf - --exclude=./node_modules --exclude=./.git --exclude=./build --exclude=./web/dist --exclude='./.env*' --exclude='./*.log' .) | (cd "$C/repo" && tar xf -) || stop 'the repository could not be copied'
if find "$C/repo" -maxdepth 2 -name '.env*' | grep -q .; then stop 'a .env file was copied: it must not be'; fi
(cd "$C/repo" && find . -type f -print0 | sort -z | xargs -0 sha256sum) > "$C/evidence/repository-as-copied.sha256" || stop 'the copy of the repository could not be listed'
say "the repository was copied without node_modules, .git, build output and .env files: $(wc -l < "$C/evidence/repository-as-copied.sha256") files"

# ---- what this gate adds
mkdir -p "$C/repo/shared/src/ghost-engine"
cat > "$C/repo/shared/src/ghost-engine/profile.ts" <<'V56A_FILE_00'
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
V56A_FILE_00
mkdir -p "$C/repo/shared/src/ghost-engine"
cat > "$C/repo/shared/src/ghost-engine/doors.ts" <<'V56A_FILE_01'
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
V56A_FILE_01
mkdir -p "$C/repo/shared/src/ghost-engine"
cat > "$C/repo/shared/src/ghost-engine/order.ts" <<'V56A_FILE_02'
/**
 * An order for a GHOST market, as a wallet makes one.
 *
 * A GHOST market has no order book anybody can read. An order is a note in
 * the shielded pool, owned by the market's address, which carries its terms:
 * the side, a limit price, the last slot it may be filled in, and the
 * shielded address to pay. The GHOST service reads the note with its viewing
 * key, fills it by the rules of the launch profile, and pays that address in
 * the same transaction. An order that is not filled by its last slot can be
 * paid back to the address it names: its maker builds that transaction.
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
import { ShieldedAddress, type ShieldedKeypair, X25519PublicKey, bytes16, bytes32, poseidon } from '@heliuslabs/spr/keypair';
import { ownerUtxoHash } from '@heliuslabs/spr/transaction';
import type { Side } from './profile.js';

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
 * shielded keypair of whoever makes it: the body is encrypted under a key of
 * this deposit alone, which the maker derives from her own viewing key and
 * the order's hash, so she can open it again and nobody else but the service
 * can.
 */
export function publicOrder(maker: ShieldedKeypair, order: PublicOrder): BuiltPublicOrder {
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
export function creationDeposit(creator: ShieldedKeypair, market: MarketAddress, supply: bigint, splInterfaceBump: number, notes: readonly [CreationNote, CreationNote]): Uint8Array {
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
V56A_FILE_02
mkdir -p "$C/repo/shared/src/ghost-engine"
cat > "$C/repo/shared/src/ghost-engine/instructions.ts" <<'V56A_FILE_03'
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
import { type ShieldedKeypair, bytes32 } from '@heliuslabs/spr/keypair';
import { ownerUtxoHash } from '@heliuslabs/spr/transaction';
import { type Lifetime, composeV1, priorityFeeFor } from '../tx.js';
import type { DoorInstruction } from './doors.js';
import {
  type BuiltPublicOrder, type CreationNote, type MarketAddress, type MarketCreation, type PublicOrder,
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
 * that holds the lamports, signs and pays; `maker` is the shielded keypair of
 * the same person, to which what the order buys is paid.
 */
export async function publicOrderInstruction(program: Address, wallet: Address, maker: ShieldedKeypair, order: PublicOrder): Promise<PublicOrderInstruction> {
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
 * her shielded keypair.
 */
export async function creationDepositInstruction(program: Address, wallet: Address, creator: ShieldedKeypair, market: MarketAddress, notes: readonly [CreationNote, CreationNote]): Promise<Instruction> {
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
 * both; `creator` her shielded keypair, to whose owner her share of every fee
 * is paid for as long as the market trades. The market can be opened when
 * both have landed: the service makes the opening, and she sends it.
 */
export async function marketCreationInstructions(program: Address, wallet: Address, creator: ShieldedKeypair, market: NewMarket): Promise<MarketCreationInstructions> {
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
V56A_FILE_03
mkdir -p "$C/repo/shared/src/ghost-engine"
cat > "$C/repo/shared/src/ghost-engine/draw.ts" <<'V56A_FILE_04'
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
V56A_FILE_04
mkdir -p "$C/repo/shared/src/ghost-engine"
cat > "$C/repo/shared/src/ghost-engine/index.ts" <<'V56A_FILE_05'
/**
 * The GHOST engine, for the launchpad: the arithmetic of a market, the doors
 * of the service that runs the markets, the orders a wallet can make, and
 * the instructions and transactions that carry them.
 */
export * from './profile.js';
export * from './doors.js';
export * from './order.js';
export * from './instructions.js';
export * from './draw.js';
V56A_FILE_05
mkdir -p "$C/repo/server/src"
cat > "$C/repo/server/src/ghost-engine.ts" <<'V56A_FILE_06'
/**
 * The GHOST engine, as this site's pages may ask it.
 *
 * The service that runs GHOST markets listens on its own machine and knows
 * nobody: whoever reaches its door may ask anything. This router is what
 * stands between it and the public. It passes on five things and nothing
 * else:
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
import express from 'express';
import { DoorError, type GhostDoors, type Hex32, ghostDoors, isHex32 } from '../../shared/src/ghost-engine/doors.js';
import { FEE_TIERS_BPS, GRADUATION_QUOTE, GRADUATION_VALUATION, START_VALUATION, SUPPLY, curveProgress } from '../../shared/src/ghost-engine/profile.js';
import { asyncRoute, clientIp, type RateLimiter, sendError } from './http.js';

/** How long what the service showed is kept here, in milliseconds. A view changes once in many slots. */
const KEPT_MS = 2_000;
/** What one visitor may ask in a minute. */
const READS_A_MINUTE = 120;
const WRITES_A_MINUTE = 6;
const AMOUNT = /^(0|[1-9][0-9]{0,19})$/;
const U64 = (1n << 64n) - 1n;

export interface GhostEngineOptions {
  /** A client of the service's doors, in place of one made from the address. For tests. */
  readonly doors?: GhostDoors;
  /** The clock. For tests. */
  readonly now?: () => number;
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
  function route(kind: 'read' | 'write', handler: (service: GhostDoors, request: express.Request, response: express.Response) => Promise<unknown>) {
    return asyncRoute(async (request, response) => {
      response.setHeader('cache-control', 'no-store');
      if (!limiter.take(`ghost-engine:${kind}:${clientIp(request)}`, kind === 'read' ? READS_A_MINUTE : WRITES_A_MINUTE, 60_000)) {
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
    route('write', async (service, request, response) => {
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
V56A_FILE_06
mkdir -p "$C/repo/web"
cat > "$C/repo/web/ghost-engine.html" <<'V56A_FILE_07'
<!doctype html><html lang="en"><head>
<!--#head-->
<title>GHOST engine — markets shown in steps | privacycash.fun</title>
<meta name="description" content="A GHOST market shows its price in steps and rounded, and keeps its orders out of sight. Read what a market is shown to be worth and what an order would get. Test stage: not deployed, not audited.">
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
<p class="hint" id="engine-quote-state">An order names its own limit. It is filled at the market's true price or not at all, so an estimate can only be wrong in what it promises, never in what is taken.</p></section>
<section class="section" aria-labelledby="engine-rules-title"><div class="section-head"><div><span class="eyebrow">03 / THE SAME FOR EVERY MARKET</span><h2 id="engine-rules-title">The launch profile</h2></div></div>
<dl class="engine-facts"><div><dt>Supply</dt><dd>1,000,000,000 tokens, all of it on the curve</dd></div><div><dt>First price</dt><dd>30 SOL for the whole supply</dd></div><div><dt>The curve is complete at</dt><dd>420 SOL for the whole supply</dd></div><div><dt>Fee</dt><dd>2%, 3% or 4%, chosen once by the creator</dd></div><div><dt>Who gets the fee</dt><dd>Three tenths the creator, the rest the platform</dd></div><div><dt>After the curve</dt><dd>A pool of everything the curve collected. Nobody can take it out.</dd></div></dl>
<p class="hint">Confidential, not anonymous. A deposit names its maker and its amount, as any deposit into the shielded pool does. Whoever runs the service that fills the orders can read every order.</p></section>
</main><!--#footer--></div><script type="module" src="/src/pages/ghost-engine.ts"></script></body></html>
V56A_FILE_07
mkdir -p "$C/repo/web/src"
cat > "$C/repo/web/src/ghost-engine.ts" <<'V56A_FILE_08'
/**
 * The GHOST engine, as a page asks this site for it.
 *
 * The site passes on what a market is shown to be worth and what an order
 * would get against what is shown. Amounts travel as text and are whole
 * numbers here: lamports, and base units of a token.
 */
import { type Address, address, getAddressEncoder } from '@solana/kit';
import { GRADUATION_VALUATION, SUPPLY, type Phase, type Side } from '../../shared/src/ghost-engine/profile.js';

export type ShownMarket = { shown: true; slot: bigint; phase: Phase; valuation: bigint; progress: number } | { shown: false; why: 'no_such_market' | 'not_open' };
export type Estimate = { quoted: true; out: bigint; fee: bigint; price: bigint; change: bigint; graduates: boolean } | { quoted: false; why: string };

/** The site did not have an answer: the engine is not connected, did not answer, or the question was none. */
export class EngineUnavailable extends Error {
  constructor(readonly code: string, message: string) {
    super(message);
    this.name = 'EngineUnavailable';
  }
}

/** A mint as the engine's doors take it: 32 bytes in hex. Throws for what is no address. */
export function mintHex(mint: string): string {
  const bytes = getAddressEncoder().encode(address(mint.trim()) as Address);
  return Array.from(bytes, (b) => b.toString(16).padStart(2, '0')).join('');
}

async function ask(path: string): Promise<Record<string, unknown>> {
  let response: Response;
  try {
    response = await fetch(`/api/ghost-engine${path}`, { headers: { accept: 'application/json' } });
  } catch {
    throw new EngineUnavailable('NO_ANSWER', 'This site did not answer.');
  }
  const body = (await response.json().catch(() => ({}))) as { error?: { code?: string; message?: string } } & Record<string, unknown>;
  if (!response.ok) throw new EngineUnavailable(body.error?.code ?? 'NO_ANSWER', body.error?.message ?? 'The GHOST engine did not answer.');
  return body;
}

const whole = (value: unknown): bigint => (typeof value === 'string' && /^(0|[1-9][0-9]*)$/.test(value) ? BigInt(value) : 0n);

export async function showMarket(mint: string): Promise<ShownMarket> {
  const o = await ask(`/market/${mintHex(mint)}`);
  if (o['shown'] !== true) return { shown: false, why: o['why'] === 'not_open' ? 'not_open' : 'no_such_market' };
  return { shown: true, slot: whole(o['slot']), phase: o['phase'] === 'pool' ? 'pool' : 'curve', valuation: whole(o['valuation']), progress: typeof o['progress'] === 'number' ? o['progress'] : 0 };
}

export async function estimate(mint: string, side: Side, amount: bigint): Promise<Estimate> {
  const o = await ask(`/quote/${mintHex(mint)}?side=${side}&amount=${amount.toString()}`);
  if (o['quoted'] !== true) return { quoted: false, why: String(o['why'] ?? '') };
  return { quoted: true, out: whole(o['out']), fee: whole(o['fee']), price: whole(o['price']), change: whole(o['change']), graduates: o['graduates'] === true };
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
V56A_FILE_08
mkdir -p "$C/repo/web/src"
cat > "$C/repo/web/src/ghost-engine.css" <<'V56A_FILE_09'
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
V56A_FILE_09
mkdir -p "$C/repo/web/src/pages"
cat > "$C/repo/web/src/pages/ghost-engine.ts" <<'V56A_FILE_10'
import '../ghost-engine.css';
import { EngineUnavailable, TOKEN_DECIMALS, estimate, lamportsPerToken, phaseWords, showMarket, typed, units } from '../ghost-engine.js';
import { mountRuntime } from '../shell.js';
import { byId, initShell, setText } from '../ui.js';

initShell('protocol');
void mountRuntime();

const mint = byId<HTMLInputElement>('engine-mint');
const side = byId<HTMLSelectElement>('engine-side');
const amount = byId<HTMLInputElement>('engine-amount');
const quoteButton = byId<HTMLButtonElement>('engine-quote');
let shown = '';

function unavailable(error: unknown, where: string): void {
  const words = error instanceof EngineUnavailable
    ? error.code === 'ENGINE_NOT_CONNECTED' ? 'The GHOST engine is not connected to this site. Nothing can be shown.' : error.code === 'RATE_LIMIT' ? 'Asked too often. Wait a minute.' : 'The GHOST engine did not answer.'
    : 'That is not a token address.';
  setText(where, words);
}

byId<HTMLFormElement>('engine-form').addEventListener('submit', (event) => {
  event.preventDefault();
  void (async () => {
    byId('engine-facts').hidden = true;
    byId('engine-curve').hidden = true;
    quoteButton.disabled = true;
    shown = '';
    setText('engine-state', 'Asking…');
    try {
      const market = await showMarket(mint.value);
      if (!market.shown) {
        setText('engine-state', market.why === 'not_open' ? 'This market is created and not open yet.' : 'The engine runs no market for this token.');
        return;
      }
      shown = mint.value;
      setText('engine-state', 'Shown in steps, and rounded.');
      setText('engine-phase', phaseWords(market.phase));
      setText('engine-valuation', `${units(market.valuation, 9, 4)} SOL`);
      setText('engine-price', `${units(lamportsPerToken(market.valuation), 9)} SOL`);
      setText('engine-slot', market.slot.toString());
      byId('engine-progress').style.width = `${Math.round(market.progress * 100)}%`;
      setText('engine-progress-text', market.phase === 'pool' ? 'The curve is complete.' : `About ${Math.round(market.progress * 100)}% of the way to a pool.`);
      byId('engine-facts').hidden = false;
      byId('engine-curve').hidden = false;
      quoteButton.disabled = false;
    } catch (error) {
      unavailable(error, 'engine-state');
    }
  })();
});

side.addEventListener('change', () => {
  const buy = side.value === 'buy';
  setText('engine-amount-label', buy ? 'You pay' : 'You sell');
  setText('engine-amount-unit', buy ? 'SOL' : 'tokens');
  byId('engine-quote-facts').hidden = true;
});

byId<HTMLFormElement>('engine-quote-form').addEventListener('submit', (event) => {
  event.preventDefault();
  void (async () => {
    const buy = side.value === 'buy';
    const value = typed(amount.value, buy ? 9 : TOKEN_DECIMALS);
    byId('engine-quote-facts').hidden = true;
    if (!shown || value === null) {
      setText('engine-quote-state', shown ? 'That is not an amount.' : 'Show a market first.');
      return;
    }
    setText('engine-quote-state', 'Asking…');
    try {
      const q = await estimate(shown, buy ? 'buy' : 'sell', value);
      if (!q.quoted) {
        setText('engine-quote-state', q.why === 'too_small' ? 'Too small: the service does not work for the fee of such an order.' : q.why === 'not_open' ? 'This market is not open.' : 'No order of this size can be filled against what is shown.');
        return;
      }
      setText('engine-out', buy ? `${units(q.out, TOKEN_DECIMALS)} tokens` : `${units(q.out, 9)} SOL`);
      setText('engine-fee', `${units(q.fee, 9)} SOL`);
      setText('engine-graduates', q.graduates ? `Yes. ${units(q.change, 9)} SOL of it would come back.` : 'No');
      byId('engine-quote-facts').hidden = false;
      setText('engine-quote-state', 'An estimate, made from what is shown. An order names its own limit: it is filled at the market\'s true price or not at all.');
    } catch (error) {
      unavailable(error, 'engine-quote-state');
    }
  })();
});
V56A_FILE_10
mkdir -p "$C/repo/docs"
cat > "$C/repo/docs/GHOST_ENGINE.md" <<'V56A_FILE_11'
# The GHOST engine in this repository

**Stage: tested on a local validator with test keys. Not deployed. Not audited. No real funds.**

This document says what the code under `shared/src/ghost-engine/`, `server/src/ghost-engine.ts` and
`web/src/ghost-engine.ts` is, what it has been held against, and what is not there yet. It makes no claim that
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
| Public | That a deposit was made, by which wallet, and of how much: an order made by deposit names its maker and its amount. Every transaction, also one that failed. The valuation, in steps and rounded: a trade large enough moves it for everybody to see. |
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
| `shared/src/ghost-engine/order.ts` | What a wallet builds without a proof: a market's address, an order's terms and hash, a public order (a deposit), the creation of a market and its two notes. |
| `shared/src/ghost-engine/instructions.ts` | Each of those as a whole instruction, with its accounts; both instructions of a creation from what a creator decides and draws; the opening of a market as the service hands it out; and the transaction each travels in, made with this repository's own `shared/src/tx.ts`. |
| `shared/src/ghost-engine/draw.ts` | What a wallet draws at random for an order or a creation: blindings, salts, tags, a nonce. |
| `server/src/ghost-engine.ts` | What this site passes on to the public: `/api/ghost-engine/market/:mint`, `/quote/:mint`, `/opening/:mint`, `/register`, `/claim`, `/profile`. Never the service's status, never a turn. |
| `web/ghost-engine.html`, `web/src/pages/ghost-engine.ts` | A page that shows a market as the engine shows it and gives an estimate. It builds no transaction. |

The service listens on its own machine and knows nobody. Set `GHOST_ENGINE_URL` to its door, as
`http://127.0.0.1:<port>`, on the machine that runs both. Without it every route says that the engine is not
connected, and the rest of the site is as it was.

## What it has been held against

The engine is tested by gates: scripts that build it, run a scenario on a local validator, and keep what the run
left. The tests in `tests/ghost-engine-*.test.ts` read such a run where `GHOST_ENGINE_RUN` says it is. The run
holds test keys and is never part of this repository; without it those tests say that they were skipped.

Against the run of the engine gate V54B:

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
shielded address with the service (`POST /api/ghost-engine/register`) before she asks for her share.

The run was made with the pool's Rust SDK, version 0.10.0. What is built here is built with the JavaScript SDK
this repository pins, `@heliuslabs/spr` 0.9.0-alpha. That the two agree on every one of those bytes is what
these tests show. Six things come from the SDK's `internal` module, which may change without notice: the codec
of a deposit into a ring, the hash of bytes as the pool's circuits take it, the nullifier key that is nobody's,
and for the accounts of a deposit into a ring `depositAccounts`, `depositLayout` and `ringAuthAddress`. The SDK
is pinned to one exact version, and the tests fail if any of the six moves.

## What is not here

- **Orders from shielded notes, and selling.** Both need a proof of the pool. The JavaScript SDK has the
  functions; they need the pool's prover, which was not reachable where this was written. Nothing here builds
  one.
- **Paying an order back.** A maker whose order lapsed builds that transaction herself, with a proof of the
  refund relation. Nothing here makes that proof.
- **A wallet flow.** The instructions and their transactions are built and, in the two tests on a ledger,
  signed with test keys and sent. No page calls them yet: the page has no button that signs.
- **A deposit into a trader's own shielded balance in the ring.** The run's two fundings are taken from the run
  as they were. A wallet that funds itself has to find its note again afterwards, and that belongs with the
  orders from shielded notes.
- **A deployed program, a ring the pool's governance has activated, a service on a real network.** None exists.
  The program id in the tests is 32 bytes nobody holds a key for.
- **An independent review and a production proving setup.** The engine's proofs are made with test keys that
  anybody can forge. Until that is replaced by a real setup and the relations, the program and the service have
  been reviewed by somebody else, nothing here may hold real funds.

## Running the tests

```bash
npm test -- tests/ghost-engine                                   # what needs no run of the engine
GHOST_ENGINE_RUN=/path/to/suite-v54b.XXXXXX npm test -- tests/ghost-engine   # all of it but the ledger
```

The ledger test also needs `GHOST_ENGINE_LEDGER`, the address of a local validator that was started anew from
that run's accounts and programs. The test with the service needs such a validator too, and the service built
from the run's sources (`GHOST_ENGINE_SERVICE`), a copy of the run's folder of the market relation
(`GHOST_ENGINE_RELATION`), a folder for the service's work (`GHOST_ENGINE_SERVICE_HOME`), and the pool's prover
running where the engine's runs expect it. The gate that delivered this code builds and starts all of it and
stops it again; its script shows the commands.
V56A_FILE_11
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-run.ts" <<'V56A_FILE_12'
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

/** Why the tests that need a run were skipped. */
export const NO_RUN = 'GHOST_ENGINE_RUN does not name a passed candidate of the engine gate (V54B)';

export const hex = (bytes: Uint8Array): string => Buffer.from(bytes).toString('hex');
export const unhex = (text: string): Uint8Array => new Uint8Array(Buffer.from(text, 'hex'));
export const same = (a: Uint8Array, b: Uint8Array): boolean => a.length === b.length && a.every((x, i) => x === b[i]);

function run(): string {
  if (!RUN || !existsSync(join(RUN, 'evidence', 'v54b-results.sha256'))) throw new Error(NO_RUN);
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
V56A_FILE_12
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-profile.test.ts" <<'V56A_FILE_13'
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
V56A_FILE_13
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-doors.test.ts" <<'V56A_FILE_14'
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
V56A_FILE_14
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-order.test.ts" <<'V56A_FILE_15'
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
V56A_FILE_15
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-http.test.ts" <<'V56A_FILE_16'
/**
 * What this site passes on of the GHOST engine, over real HTTP: the five
 * things the public may ask, and nothing of what is for whoever runs the
 * service.
 */
import express from 'express';
import type { AddressInfo } from 'node:net';
import { describe, expect, it } from 'vitest';
import { ghostEngineRouter } from '../server/src/ghost-engine.js';
import { RateLimiter } from '../server/src/http.js';
import { DoorError, type GhostDoors } from '../shared/src/ghost-engine/doors.js';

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

async function withServer(doors: GhostDoors | undefined, run: (url: string) => Promise<void>, url?: string) {
  const app = express();
  app.use('/api/ghost-engine', ghostEngineRouter(url, new RateLimiter(), doors ? { doors } : {}));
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
    });
  });
});
V56A_FILE_16
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-web.test.ts" <<'V56A_FILE_17'
/** What the engine's page does with numbers and addresses: whole numbers in, text out, nothing through a float. */
import { describe, expect, it } from 'vitest';
import { lamportsPerToken, mintHex, phaseWords, typed, units } from '../web/src/ghost-engine.js';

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
});
V56A_FILE_17
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-instructions.test.ts" <<'V56A_FILE_18'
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
V56A_FILE_18
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-ledger.test.ts" <<'V56A_FILE_19'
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
import { beforeAll, describe, expect, it } from 'vitest';
import {
  COMPUTE_UNITS, POOL_TREE, createMarketInstruction, creationDepositInstruction, ghostTransaction, publicOrderInstruction,
} from '../shared/src/ghost-engine/instructions.js';
import { type MarketAddress, type OrderTerms, SOL_ASSET, depositNoteHash, marketAddress, ringElement } from '../shared/src/ghost-engine/order.js';
import { SUPPLY } from '../shared/src/ghost-engine/profile.js';
import { addSignature } from '../shared/src/signing.js';
import { decompileMessage } from '../shared/src/tx.js';
import { RUN, accountAfter, butForSlot, fixtureBytes, markets, ringAsRegistered, roles, same, script, serviceSeed, transaction, transactions, unhex, walletSeeds } from './ghost-engine-run.js';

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
});

if (!RUN || !LEDGER) describe('the transactions of this repository on a ledger', () => {
  it.skip(NO_LEDGER, () => {});
});
V56A_FILE_19
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-service.test.ts" <<'V56A_FILE_20'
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
 * folder of the market relation, and `GHOST_ENGINE_SERVICE_HOME` a folder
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
const HOME: string | undefined = process.env['GHOST_ENGINE_SERVICE_HOME'] || undefined;
const RECORD: string | undefined = process.env['GHOST_ENGINE_LEDGER_RECORD'] || undefined;
const ALL = Boolean(RUN && LEDGER && SERVICE && RELATION && HOME);
const NOT_ALL = 'the run, a validator started from it, the service built from it, a copy of its market relation and a folder for the service are not all named';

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
      [join(home, 'master.txt'), hex(platform.toBytes()), join(run, 'tools', 'xark'), RELATION ?? '', join(home, 'work'), LEAST_FEE.toString(), LEDGER ?? '', first.toString(), '100', '127.0.0.1:0', '0', STEP_SLOTS.toString(), DIGITS.toString(), '-'],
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
V56A_FILE_20
(cd "$C/repo" && sha256sum -c --quiet - <<'V56A_PINS'
4e957c5454c66612c42e3377621a3b012732d7703dee27d748a71f0ce1edf06e  shared/src/ghost-engine/profile.ts
96045f5bb4af469663de4512e9f05add5418809301efa5b5f66299365092c2ad  shared/src/ghost-engine/doors.ts
117eecf8361c4927ec18151ced18251e9c4d06fd0ead7753bb56dffb0249a173  shared/src/ghost-engine/order.ts
f693e258a084b11733da3f9fd7e0d0a1329b59e344e69b04ee50f1a815cebd41  shared/src/ghost-engine/instructions.ts
89206983d3159626d21cbfdc0bb981bf073a7b8a267cccd22bcdcded114562f1  shared/src/ghost-engine/draw.ts
cc9fe2edeea1f795e4d49f20a7c423edcab2798f2ce2812830698fcabd627b25  shared/src/ghost-engine/index.ts
f62b4c7703dae3dabc3d8bad130a4c8221bef22a629c7dc7dafbf0956b94c762  server/src/ghost-engine.ts
1e1058c80fa659432f64f3d88484fcf1244811e93bb205f4bb79ff34c4f1fceb  web/ghost-engine.html
fad865c0885fd2cbb5616fab86b16a4bcae8818694cb22215b5203904367957c  web/src/ghost-engine.ts
a2e772e0add5ab92c05d89f0ba362c309f3c897ada17178aec674414851f7f3f  web/src/ghost-engine.css
708bd9925a3cdf235a4dbbf3f68c79607f2fbef7b7e7148c09bca1a6c00bdf63  web/src/pages/ghost-engine.ts
b671d15d75c222aa3f1a7a109e3a938de37a13223084eefd2bf43d4938cb0da6  docs/GHOST_ENGINE.md
07bbccf934b72a5d40b1b68b02e75df2756101b9a7ca22c663dea2a9da04bf3a  tests/ghost-engine-run.ts
96f665e185b51bbabeb29b98af8bfcb4ba2c9e5bd185592ea28a447bfdf64280  tests/ghost-engine-profile.test.ts
e215aae31d08fdf623724a7fe6077e050cf3c3017dd2794f9f62eb3ac85d3654  tests/ghost-engine-doors.test.ts
3cbfacfd60c1c0f55d43d535447db2f2c337ccc6844d2d5f847f2d555450b4e0  tests/ghost-engine-order.test.ts
66caa1a277c998becbf441f4c53cff2ede0859e7d9f50fb6086dab0b3301afec  tests/ghost-engine-http.test.ts
dea594d19f008fd6529feca82379c5da9876a7567c90b0c081a8989188894d17  tests/ghost-engine-web.test.ts
e42bf4762c62c5d79d8b28e3dd66769c7bf79bad496ff7367fd544ec2944f1da  tests/ghost-engine-instructions.test.ts
271226137c881ace2af0d043b9c1f297f36147342c49f8ab5b77daadd0d55b40  tests/ghost-engine-ledger.test.ts
7614ddb75cd9cbca941841eab8304bed27a831a4528a11c552bb5533d2b352db  tests/ghost-engine-service.test.ts
V56A_PINS
) || stop 'a file this gate wrote is not the one it pins'
cp "$C/repo/docs/GHOST_ENGINE.md" "$C/GHOST_ENGINE.md"
cat > "$C/TOGETHER.md" <<'V56A_NOTES'
# V56A: the launchpad and the service, together on a ledger

LOCAL TEST ONLY. Nothing is deployed. The only keys that sign are the run's test wallets and the service's test
key, and what they sign goes to a validator on this machine that this gate starts and stops.

## 1. What this gate is

V55B put the launchpad's transactions on a ledger, up to the point where a market is created. There it stopped:
a market is opened by a proof, and the service makes that proof. This gate goes on. It runs the service beside
the ledger and lets the launchpad's code go the whole public way of a market with it: create, open, buy, be
filled, pay the creator.

It takes the place of V55B. It runs everything V55B ran, and its patch holds everything that one's patch held.

The gate never writes to your repository. It works on a copy inside its own folder and leaves a patch. Its two
ledgers and the service's work are in that folder. The validator and the service are stopped when the gate
ends, however it ends. The one thing it uses outside its folder is the build cache of the workspace, as the
engine gates do, so that the service is built in seconds and not from nothing.

## 2. What was added since V55B

Two new files, and three of V55B's changed. With V55B's: 21 new files and four lines in two of yours, the same
four lines as before.

`ge/` stands for `ghost-engine`.

| File | What it is |
|---|---|
| `shared/src/ge/draw.ts` (new) | What a wallet draws at random: blindings, salts, tags, a nonce |
| `tests/ghost-engine-service.test.ts` (new) | The launchpad and the service on a ledger. Skipped unless told where |
| `shared/src/ge/instructions.ts` | Now also: both instructions of a creation, from what a creator decides |
| `tests/ghost-engine-instructions.test.ts` | Two more tests, for those two things |
| `shared/src/ge/index.ts`, `docs/GHOST_ENGINE.md` | Export and describe what is new |

**The creation from what a creator decides.** Until now the test put a creation together from parts, with
values read off the run. `marketCreationInstructions` takes what a creator decides (the mint, the fee, a name)
and what she draws, and gives the two instructions to send. Against the run it is held on paper: from the run's
blindings alone it gives the run's two instructions, for each of the three markets.

**What a wallet draws.** `draw.ts` uses the platform's own randomness, in a browser and on a server. Every 32
bytes it draws begin with a zero byte, so that the pool's circuits can take them as numbers.

## 3. What the run shows

Everything V55B showed, again: the tests on paper (40 now), and the 21 transactions on the first ledger.

**New: the launchpad and the service on a second ledger.** The gate builds the service from the sources of your
V54B run and starts it beside a validator that is new. Your server routes stand in front of the service's door,
with nothing but the door's address. Then:

| What the launchpad's code does | What is checked |
|---|---|
| Starts the service, reads what it says of itself | its wallet and address are the ones JavaScript derives |
| Creates a market the run does not have, at a fee the run did not give it | the site says: not open |
| Asks the site for the opening before the supply is there | the site says: not ready |
| Deposits the supply, asks again, sends the opening as the creator | open, at 30 SOL for the supply |
| Asks the site what 2 SOL would buy | the estimate is the launchpad's own arithmetic |
| Makes that order with the least limit that can be filled | the service fills it |
| Waits for the step to end | the price is where the launch profile puts it |
| The same for a second trader, with half a SOL | the same, from where the first left the market |
| The creator registers her address and asks for her share | the service pays it; the price does not move |

Seven transactions are sent by the launchpad's code. Three more are the service's own: the two fills and the
payment. The service makes four application proofs (the opening, two fills, the payment) and, on your machine,
the pool proofs for them with your prover. The launchpad's code makes no proof.

Then the gate looks for itself, without the test:

- the circuit tool verifies again each of the four application proofs the service left in its work folder;
- the validator is asked for each of the seven transactions by its signature: each succeeded, was paid for by
  the wallet that is to pay for it, and is the instruction it is said to be; the opening is of the market that
  was created;
- the validator is asked for everything the service's wallet paid for: three transactions, each a market door
  with its payload on that market, each succeeded, and the wallet holds 31,500 lamports less.

**The price check is exact, and it is two checks.** The service shows a market in steps and rounded: here a
step is 8 slots and the valuation has 3 digits, so that the gate does not wait a minute for each step. The
estimate the site passes on is made from what is shown, and has to be the launchpad's arithmetic on what is
shown. The fill is made from the market as it is, and the price shown after it has to be the launchpad's
arithmetic on the market as it is, rounded. The test makes each order with the least limit that can still be
filled: were the launchpad's arithmetic off by one, the order would not be filled.

**One thing this showed that the page has to know.** The service pays a creator's share only to an address it
has been told. The market's account holds a commitment to that address and no more. The first time I ran this,
the service answered the creator's request with "no address" and paid nothing. A creator has to register her
shielded address with the service before she asks. The launch flow should do that at creation, unasked.

## 4. What it does not show

- **What a trader was paid.** The check is the price: it moves by exactly what the purchase must move it. The
  note the trader was paid with is not opened. Reading it needs the trader's wallet to find its notes, which
  belongs with the next stage.
- **A sale, an order from shielded notes, a refund.** They need the pool's prover from JavaScript.
- **A market that completes its curve.** Two small purchases, both on the curve.
- **A service that runs by itself.** Here whoever runs the service asks it for each turn, through the door
  that is the operator's alone. Your site does not pass that door on, and the test does not go through the site
  for it. The engine gate shows the service working unasked.
- **Steps as you will have them.** 8 slots and 3 digits here. I suggested 150 slots and 3 digits for real use.
- **A browser wallet, and a real network.** As before: test keys in a script, one local validator.
- **Anything going wrong on the way.** No refused order, no lapsed order, no restart of the service, no
  indexer. The engine gate has those, on its side.

## 5. What is not built

- **A page that signs.** Everything a launch and a public purchase need is now there as functions and tested
  on a ledger. The page still only shows and estimates. The wallet flow is next, with the first browser test.
- **An order from shielded notes, a sale, a refund, funding one's own shielded balance, finding one's notes.**
  All of it needs the pool's prover and indexer from JavaScript. That is the stage after the wallet flow, and
  its first step is to try the JavaScript SDK against your local prover.
- **Your listings, and a real network.** As before.

## 6. What is yours to decide

Nothing new for this gate. From before, and still open:

1. Who proves a refund: the maker in her browser, or the service for her.
2. Where the listings are, for the change to "$PRV only".
3. Whether the page `/ghost-engine` goes public now, with its "test stage" label.
4. The step and the digits of the shown price. I suggested 150 slots and three digits.
5. The letter to Helius. Activation of a ring is theirs to do and takes the longest.

And whether this patch goes into your repository. Read it first. It replaces the patch of V55B.

## 7. What is in the candidate

- `repo/`: the copy of your repository with the new files in it, without `node_modules`, `.git`, build output
  and `.env` files. No `.env` file was read or copied.
- `ghost-engine-v56a.patch`: everything that was added and changed, 23 files. It was applied to a second fresh
  copy of your repository and gave exactly the files that were tested.
- `GHOST_ENGINE.md`: the document the patch adds to `docs/`.
- `host/`, `circuit/`, `refund/`: the sources of the service, copied from the run, and the build of the market
  relation the service proves in. `bin/ghost-service`: the service as it was built here and run.
- `service/`: the service's work folder with its journal, its record of the ledger, the four application
  proofs, and `service.stderr.txt`, what it said. `service/master.txt` is the run's test master secret, which
  is no secret.
- `evidence/tests-against-the-run.*`, `tests-on-the-ledger.*`, `tests-with-the-service.*`: the three test
  runs, each by name, as text and as the report the gate reads.
- `evidence/ledger-transactions.tsv`, `service-transactions.tsv`: what was sent to each ledger, by signature.
- `evidence/verify-service-*.txt`: the circuit tool on each proof of the service.
- `evidence/build-service.txt`: the build of the service.
- `evidence/ledger.*`, `ledger-service.*`: each validator, what it said, and the genesis of its ledger. The
  ledgers themselves were removed again but for their genesis files.
- `evidence/tests-whole-suite.*`, `typecheck-node.txt`, `typecheck-web.txt`, `web-build.txt`: your own checks.
- `evidence/repository-as-copied.sha256`: every file of the copy before anything was added.
- `evidence/v56a-results.sha256`: seals the candidate.
V56A_NOTES
cat > "$C/DO_NOT_DEPLOY.txt" <<'NOTICE'
TEST ONLY. The launchpad's client of the GHOST engine, its transactions, and the two together with the engine's service: code and tests added to a copy of the launchpad's repository, held against a run of the engine gate V54B that was made on a local validator with seeded test keys, sent to local validators this gate starts itself and stops again, and run beside the engine's service, which this gate builds from that run's sources and stops again. Nothing here was deployed. The only transactions that are signed here are signed with the run's test wallets, which anybody can rebuild, and by the service with the key its test master secret makes, which is no secret; they go to a validator on this machine that listens on this machine only. None of the run's keys may be used for anything else, and none of it belongs in the repository. The tests show that the launchpad's code builds the bytes and names the accounts the engine's run sent, that a validator with the run's programs takes the launchpad's transactions as it took the run's, and that the launchpad's code and the service together create, open and trade a market on a local ledger, with the service making every proof. They do not show an order from shielded notes, a sale, a refund, a market that completes its curve, a browser wallet, a service that runs unattended or on a real network, or anything about real funds: none of that is built or shown here. The program id of the tests is 32 bytes nobody holds a key for. The proofs are made with test keys anybody can forge. No independent review has looked at the engine or at this code. No real funds, no public RPC, no deployment. Do not upload the run's fixtures, snapshots or work folders.
NOTICE

# ---- the three lines it changes in files of the repository: each where the file has the line it follows, once
py - "$C/repo" <<'V56A_EDITS' || stop 'a line this gate changes in a file of the repository could not be added: the message above says which. Your repository may have moved on since this gate was written.'
import sys
from pathlib import Path
repo = Path(sys.argv[1])
EDITS = [('server/src/index.ts', "import { nativeMarketsRouter } from './native-markets.js';", ["import { ghostEngineRouter } from './ghost-engine.js';"]), ('server/src/index.ts', "  api.use('/ghost-markets', nativeMarketsRouter(env.heliusRpcUrl, limiter));", ["  // The GHOST engine's service, if one runs beside this server: GHOST_ENGINE_URL is its door, as http://127.0.0.1:port.", "  api.use('/ghost-engine', ghostEngineRouter(process.env['GHOST_ENGINE_URL'], limiter));"]), ('web/vite.config.ts', "        ghostMarkets: resolve(root, 'ghost-markets.html'),", ["        ghostEngine: resolve(root, 'ghost-engine.html'),"])]
for name, after, add in EDITS:
    p = repo / name; raw = p.read_bytes(); eol = '\r\n' if b'\r\n' in raw else '\n'; text = raw.decode('utf-8'); lines = text.split(eol)
    at = [i for i, l in enumerate(lines) if l == after]
    assert len(at) == 1, f'{name}: the line this gate adds after is there {len(at)} times, not once: {after.strip()[:80]}'
    assert not any(a.strip() in text for a in add), f'{name}: already has what this gate adds'
    lines[at[0] + 1:at[0] + 1] = add; p.write_bytes(eol.join(lines).encode('utf-8'))
    print(f'GHOST V56A {name}: {len(add)} line(s) added after "{after.strip()[:70]}"')
V56A_EDITS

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
report_says(){ py - "$@" <<'V56A_REPORT'
import json, os, sys
report, repo, files_wanted, tests_wanted, must = sys.argv[1], os.path.realpath(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]), sys.argv[5:]
def stop(why):
    print(f'GHOST V56A the report of the test runner: {why}', file=sys.stderr); sys.exit(1)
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
print(f'GHOST V56A the test runner reports {len(files)} test file(s) and {len(tests)} tests: all passed, none skipped; the {len(must)} named tests are among them')
V56A_REPORT
}
(cd "$C/repo" && GHOST_ENGINE_RUN="$S" "${VITEST[@]}" --reporter=verbose --reporter=json --outputFile.json="$C/evidence/tests-against-the-run.json" tests/ghost-engine-profile.test.ts tests/ghost-engine-doors.test.ts tests/ghost-engine-order.test.ts tests/ghost-engine-http.test.ts tests/ghost-engine-web.test.ts tests/ghost-engine-instructions.test.ts) > "$C/evidence/tests-against-the-run.txt" 2>&1 || { show "$C/evidence/tests-against-the-run.txt" ' × |FAIL|Error'; stop 'a test of the engine client failed against the run'; }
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
)
report_says "$C/evidence/tests-against-the-run.json" "$C/repo" 6 40 "${MUST[@]}" || stop 'the tests against the run: the report of the test runner does not say what this gate needs. The line above says what is missing.'
plain "$C/evidence/tests-against-the-run.txt" | grep -E '^(doors|profile): ' > "$C/evidence/counted-against-the-run.txt" || stop 'the tests did not say how much of the run they held the code against'
grep -q '^doors: ' "$C/evidence/counted-against-the-run.txt" || stop 'the test of the doors did not say how many questions of the run it sent'
grep -q '^profile: ' "$C/evidence/counted-against-the-run.txt" || stop 'the test of the quotes did not say how many quotes of the run it computed'
sed 's/^/GHOST V56A /' "$C/evidence/counted-against-the-run.txt"
say "on paper: the 40 tests pass against the run of the engine, none skipped. Every instruction of the run that the launchpad builds is built with the run's accounts"

# ---- the service, built here from the sources of the run
# The sources are the run's own, which its seal covers: the common code, the service's client for a node, its
# front door, the service, and the two relations the common code includes. The crates they need are the ones the
# engine gate built in this workspace: only these sources are compiled, and nothing is downloaded. The relation
# folder is copied with its build, because the service makes its application proofs in it.
mkdir -p "$C/bin"
[[ -s "$S/host/Cargo.toml" && -s "$S/host/Cargo.lock" && -s "$S/host/src/bin/ghost-service.rs" && -s "$S/circuit/src/lib.rs" && -s "$S/refund/src/lib.rs" && -x "$S/tools/xark" && -s "$S/fixtures/master.txt" ]] || stop 'the V54B candidate does not hold the sources of the service, the circuit tool and the test master secret'
(cd "$S" && tar cf - host/Cargo.toml host/Cargo.lock host/src circuit refund) | (cd "$C" && tar xf -) || stop 'the sources of the service could not be copied from the run'
[[ -s "$C/circuit/target/xark/ghost-amm-note-binding/pk.bin" && -s "$C/circuit/target/xark/ghost-amm-note-binding/vk.bin" ]] || stop 'the V54B candidate does not hold the build of the market relation with its test keys'
say 'building the service from the sources of the run (only they are compiled: the crates they need are the ones the engine gate built here)'
(cd "$C/host" && local_run env CARGO_TARGET_DIR="$W/host/target" cargo build --release --locked --offline --bin ghost-service) > "$C/evidence/build-service.txt" 2>&1 || { tail -n 30 "$C/evidence/build-service.txt" >&2; stop 'the service did not build from the sources of the run (evidence/build-service.txt has all of it)'; }
# The file cargo leaves is the one of the package it built last under that name. That it built this one, here, is
# in what it said; the file is copied at once, and the copy is what runs.
grep -Fq "Compiling ghost-atomic-cpi-host v0.1.0 ($C/host)" "$C/evidence/build-service.txt" || stop 'cargo did not say that it compiled the service from the sources in this folder'
[[ -x "$W/host/target/release/ghost-service" ]] || stop 'the build left no service'
cp "$W/host/target/release/ghost-service" "$C/bin/ghost-service" || stop 'the service could not be copied into this folder'
say "the service is built: $(sha256sum "$C/bin/ghost-service" | cut -c1-16)... ($(wc -c < "$C/bin/ghost-service") bytes)"

# ---- the validator the run was made on: the binary that run recorded, and nothing found on PATH
mapfile -t VINFO < <(py - "$S/evidence/validator.json" "${GHOST_TEST_VALIDATOR:-}" <<'V56A_VALIDATOR'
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
V56A_VALIDATOR
)
[[ ${#VINFO[@]} == 3 ]] || stop 'the validator of the run could not be looked for'
case "${VINFO[0]}" in
  OK) ;;
  MISSING) stop "the validator the run V54B was made on is not where that run found it (${VINFO[1]}). Find the pinned Agave 4.3.2 binary with:  find \"\$HOME\" -maxdepth 6 -path '*/agave/solana-release/bin/solana-test-validator'  and put GHOST_TEST_VALIDATOR=<that path> in front of the same command";;
  VERSION) stop "this is not the pinned Agave 4.3.2 solana-test-validator: ${VINFO[1]} says: ${VINFO[2]}";;
  CHANGED) stop "the file at ${VINFO[1]} is not the validator the run V54B was made on: its digest is another. If it is the pinned Agave 4.3.2 all the same, put GHOST_TEST_VALIDATOR=${VINFO[1]} in front of the same command";;
  *) stop 'the validator of the run could not be looked for';;
esac
VALIDATOR=${VINFO[1]}
# The three programs and the starting accounts are the run's own files, read where they are. The addresses the
# programs are loaded at are the ones the run wrote down. A block of ports nobody listens on is taken; the
# validator listens on this machine only, and its faucet gives nothing.
SPP_ID=ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW; TOKEN_ID=TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA; APP_ID=6gBq2J7rg3x2ic1de6QBSXq5WLfuaLfswGz7tvmKkz6P
[[ -s "$S/spp.so" && -s "$S/token.so" && -s "$S/sbf/ghost_atomic_cpi_gate.so" && -s "$S/genesis/programs.tsv" && -d "$S/genesis/validator-accounts" ]] || stop 'the V54B candidate does not hold the three programs and the starting accounts of its run'
# Starts the validator anew, on a ledger of its own in this gate's folder: the argument is the name of that
# ledger. When it returns, the validator answers at $LEDGER.
start_validator(){
  local name=$1
  read -r RPC_PORT FAUCET_PORT GOSSIP_PORT DYNAMIC_LO DYNAMIC_HI GENESIS_MINT PROGRAM_IDS ACCOUNTS < <(py - "$S/genesis/programs.tsv" "$S/genesis/validator-accounts" <<'V56A_PORTS'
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
print(base, base + 2, base + 3, base + 8, base + 63, b58(hashlib.sha256(b'ghost-v54b-keyless-local-genesis-mint').digest()), ','.join(b58(bytes.fromhex(r[1])) for r in rows), sum(1 for f in os.listdir(sys.argv[2]) if f.endswith('.json')))
V56A_PORTS
  ) || stop 'no block of free ports was found, or the run did not write down its programs as this gate expects'
  [[ "$RPC_PORT" =~ ^[0-9]+$ && "$FAUCET_PORT" =~ ^[0-9]+$ && "$GOSSIP_PORT" =~ ^[0-9]+$ && "$DYNAMIC_LO" =~ ^[0-9]+$ && "$DYNAMIC_HI" =~ ^[0-9]+$ && -n "$GENESIS_MINT" && "$ACCOUNTS" =~ ^[0-9]+$ ]] || stop 'no block of free ports was found'
  [[ "$PROGRAM_IDS" == "$SPP_ID,$TOKEN_ID,$APP_ID" ]] || stop 'the addresses of the three programs the run wrote down are not the ones this gate loads them at'
  mkdir -p "$C/home"
  say "starting the validator the run was made on (${VINFO[2]}), anew, from the run's $ACCOUNTS starting accounts and its three programs; it listens on 127.0.0.1:$RPC_PORT only (ledger $C/$name)"
  env -i HOME="$C/home" PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb NO_PROXY=127.0.0.1,localhost \
    "$VALIDATOR" --ledger "$C/$name" --reset --quiet --bind-address 127.0.0.1 --rpc-port "$RPC_PORT" --faucet-port "$FAUCET_PORT" \
    --gossip-port "$GOSSIP_PORT" --dynamic-port-range "$DYNAMIC_LO-$DYNAMIC_HI" \
    --faucet-per-request-sol-cap 0 --faucet-per-time-sol-cap 0 --mint "$GENESIS_MINT" \
    --warp-slot 64 --ticks-per-slot 64 \
    --upgradeable-program "$SPP_ID" "$S/spp.so" none --upgradeable-program "$TOKEN_ID" "$S/token.so" none \
    --upgradeable-program "$APP_ID" "$S/sbf/ghost_atomic_cpi_gate.so" none \
    --account-dir "$S/genesis/validator-accounts" > "$C/evidence/$name.validator.txt" 2>&1 &
  VPID=$!
  LEDGER="http://127.0.0.1:$RPC_PORT"
  py - "$LEDGER" "$VPID" > "$C/evidence/$name.txt" <<'V56A_READY' || { tail -n 20 "$C/evidence/$name.validator.txt" >&2; stop "the validator did not come up (its last lines are above; evidence/$name.validator.txt has all of them)"; }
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
V56A_READY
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
)
report_says "$C/evidence/tests-on-the-ledger.json" "$C/repo" 1 6 "${ON_LEDGER[@]}" || stop 'the tests on the ledger: the report of the test runner does not say what this gate needs. The line above says what is missing.'
plain "$C/evidence/tests-on-the-ledger.txt" | grep -E '^ledger: ' > "$C/evidence/counted-on-the-ledger.txt" || stop 'the test on the ledger did not say how many transactions were confirmed'
sed 's/^/GHOST V56A /' "$C/evidence/counted-on-the-ledger.txt"
# The gate asks the validator itself: for every transaction the test wrote down, what the ledger holds under
# that signature, and whether it is the run's transaction of that name.
py - "$LEDGER" "$C/evidence/ledger-transactions.tsv" "$S/snapshots" <<'V56A_LEDGER' || stop 'what the validator holds is not what the test said it sent. The line above says what is not.'
import base64, json, sys, urllib.request
from pathlib import Path
url, record, snaps = sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3])
def stop(why):
    print(f'GHOST V56A the ledger: {why}', file=sys.stderr); sys.exit(1)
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
print(f"GHOST V56A the validator holds all {len(rows)} transactions, and each succeeded. Each is the run's transaction of its name in who pays, what it asks for and offers, its program, its accounts and its data: {built} with an instruction the launchpad's code built, {len(rows) - built} with one taken from the run. The three market accounts are the run's but for the slot each was created in")
V56A_LEDGER
end_validator ledger

# ---- the launchpad and the service together, on a second ledger that is new
start_validator ledger-service
mkdir -p "$C/service"
: > "$C/evidence/service-transactions.tsv"
(cd "$C/repo" && GHOST_ENGINE_RUN="$S" GHOST_ENGINE_LEDGER="$LEDGER" GHOST_ENGINE_SERVICE="$C/bin/ghost-service" GHOST_ENGINE_RELATION="$C/circuit" GHOST_ENGINE_SERVICE_HOME="$C/service" GHOST_ENGINE_LEDGER_RECORD="$C/evidence/service-transactions.tsv" NO_PROXY=127.0.0.1,localhost no_proxy=127.0.0.1,localhost "${VITEST[@]}" --reporter=verbose --reporter=json --outputFile.json="$C/evidence/tests-with-the-service.json" tests/ghost-engine-service.test.ts) > "$C/evidence/tests-with-the-service.txt" 2>&1 || {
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
sed 's/^/GHOST V56A /' "$C/evidence/counted-with-the-service.txt"
# Every application proof the service made is still in its work folder, with the statement it proves. The circuit
# tool verifies each one again, under the key of the market relation. No witness was left behind.
[[ -s "$C/service/work/journal.tsv" ]] || stop 'the service left no journal'
[[ -z $(find "$C/service/work" -name '*.json' -print -quit) ]] || stop 'a witness was left in the work folder of the service'
PROOFS=0; OPENED=0; FILLED=0; CLAIMED=0
for p in "$C"/service/work/*.proof; do
  [[ -s "$p/proof.bin" && -s "$p/public_inputs.bin" ]] || stop "the service left a proof without its statement: $p"
  name=$(basename "$p" .proof)
  case "$name" in open-*) OPENED=$((OPENED + 1));; fill-*) FILLED=$((FILLED + 1));; claim-*) CLAIMED=$((CLAIMED + 1));; *) stop "the service left a proof of a kind this gate does not know: $name";; esac
  (cd "$C/circuit" && "$S/tools/xark" verify --proof "$p/proof.bin" --public-inputs "$p/public_inputs.bin") > "$C/evidence/verify-service-$name.txt" 2>&1 || stop "the circuit tool did not verify the proof $name (evidence/verify-service-$name.txt)"
  grep -Fq 'Proof verified' "$C/evidence/verify-service-$name.txt" || stop "the circuit tool did not report the proof $name as verified"
  PROOFS=$((PROOFS + 1))
done
[[ "$OPENED $FILLED $CLAIMED" == '1 2 1' ]] || stop "the service left $OPENED proofs of an opening, $FILLED of a fill and $CLAIMED of a payment of a fee ledger, not 1, 2 and 1"
say "the circuit tool verified again the $PROOFS application proofs the service made: an opening, two fills, the payment of a fee ledger"
# The gate asks the validator itself: for every transaction the launchpad's code sent, and for every transaction
# the service's wallet paid for.
py - "$LEDGER" "$C/evidence/service-transactions.tsv" "$S/snapshots" "$S/fixtures/roles.txt" <<'V56A_TOGETHER' || stop 'what the validator holds is not what the launchpad and the service are said to have done. The line above says what is not.'
import base64, json, sys, urllib.request
from pathlib import Path
url, record, snaps, roles_file = sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3]), Path(sys.argv[4])
def stop(why):
    print(f'GHOST V56A the ledger: {why}', file=sys.stderr); sys.exit(1)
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
print(f"GHOST V56A the validator holds the {len(rows)} transactions the launchpad's code sent, each succeeded and each is what it is said to be: the ring's two from the run, a creation, the deposit of a supply, the opening the service made, two public orders. The wallet of the service paid for 3 transactions, each a market door with its payload on that market, and each succeeded; they cost it {spent} lamports")
V56A_TOGETHER
end_validator ledger-service

# ---- the launchpad's whole test suite, and its web build
(cd "$C/repo" && env -u GHOST_ENGINE_RUN "${VITEST[@]}" --reporter=default --reporter=json --outputFile.json="$C/evidence/tests-whole-suite.json") > "$C/evidence/tests-whole-suite.txt" 2>&1 || { show "$C/evidence/tests-whole-suite.txt" ' × |FAIL'; stop "a test of the launchpad's own suite failed with the new files in place (see evidence/tests-whole-suite.txt: if it fails in your repository without them too, it is not this gate's)"; }
py - "$C/evidence/tests-whole-suite.json" <<'V56A_WHOLE' || stop "the launchpad's whole suite: the report of the test runner does not say that it passed. The line above says what is missing."
import json, sys
try:
    r = json.load(open(sys.argv[1], encoding='utf-8'))
except (OSError, ValueError) as e:
    print(f'GHOST V56A the report of the test runner could not be read: {e}', file=sys.stderr); sys.exit(1)
files = r.get('testResults') or []; states = [a.get('status') for f in files for a in f.get('assertionResults') or []]
bad = [f.get('name') for f in files if f.get('status') not in ('passed', 'skipped', 'pending')]
if not states or bad or 'failed' in states or r.get('success') is not True:
    print(f'GHOST V56A the report of the test runner: {len(files)} test files, {states.count("failed")} tests failed, files that did not pass: {bad[:5]}', file=sys.stderr); sys.exit(1)
print(f'GHOST V56A the whole suite of the launchpad: {len(files)} test files, {states.count("passed")} tests passed, {len(states) - states.count("passed")} skipped, none failed')
V56A_WHOLE
(cd "$C/repo" && npx --no-install vite build --config web/vite.config.ts) > "$C/evidence/web-build.txt" 2>&1 || { tail -n 20 "$C/evidence/web-build.txt" >&2; stop 'the web build failed'; }
[[ -s "$C/repo/web/dist/ghost-engine.html" ]] || stop 'the web build has no page ghost-engine.html'
find "$C/repo/web/dist" -maxdepth 0 -exec rm -rf {} +
say 'the web build has the new page (the build output was removed again)'

# ---- the patch: everything this gate added and changed, against the repository as it was copied
mkdir -p "$C/before"
(cd "$R" && tar cf - server/src/index.ts web/vite.config.ts) | (cd "$C/before" && tar xf -) || stop 'the files this gate changes could not be read from the repository'
(cd "$C" && { for name in server/src/index.ts web/vite.config.ts; do diff -u --label "a/$name" --label "b/$name" "before/$name" "repo/$name" || true; done; for name in shared/src/ghost-engine/profile.ts shared/src/ghost-engine/doors.ts shared/src/ghost-engine/order.ts shared/src/ghost-engine/instructions.ts shared/src/ghost-engine/draw.ts shared/src/ghost-engine/index.ts server/src/ghost-engine.ts web/ghost-engine.html web/src/ghost-engine.ts web/src/ghost-engine.css web/src/pages/ghost-engine.ts docs/GHOST_ENGINE.md tests/ghost-engine-run.ts tests/ghost-engine-profile.test.ts tests/ghost-engine-doors.test.ts tests/ghost-engine-order.test.ts tests/ghost-engine-http.test.ts tests/ghost-engine-web.test.ts tests/ghost-engine-instructions.test.ts tests/ghost-engine-ledger.test.ts tests/ghost-engine-service.test.ts; do diff -u --label /dev/null --label "b/$name" /dev/null "repo/$name" || true; done; }) > "$C/ghost-engine-v56a.patch"
[[ $(grep -c '^+++ b/' "$C/ghost-engine-v56a.patch") == 23 ]] || stop 'the patch does not hold every file this gate added or changed'
# The patch applies to the repository as it is: tried on a second copy, never on the repository.
mkdir "$C/try"; (cd "$R" && tar cf - --exclude=./node_modules --exclude=./.git --exclude=./build --exclude=./web/dist --exclude='./.env*' .) | (cd "$C/try" && tar xf -) || stop 'the repository could not be copied a second time'
(cd "$C/try" && patch -p1 --quiet < "$C/ghost-engine-v56a.patch") || stop 'the patch does not apply to a fresh copy of the repository'
for name in shared/src/ghost-engine/profile.ts shared/src/ghost-engine/doors.ts shared/src/ghost-engine/order.ts shared/src/ghost-engine/instructions.ts shared/src/ghost-engine/draw.ts shared/src/ghost-engine/index.ts server/src/ghost-engine.ts web/ghost-engine.html web/src/ghost-engine.ts web/src/ghost-engine.css web/src/pages/ghost-engine.ts docs/GHOST_ENGINE.md tests/ghost-engine-run.ts tests/ghost-engine-profile.test.ts tests/ghost-engine-doors.test.ts tests/ghost-engine-order.test.ts tests/ghost-engine-http.test.ts tests/ghost-engine-web.test.ts tests/ghost-engine-instructions.test.ts tests/ghost-engine-ledger.test.ts tests/ghost-engine-service.test.ts server/src/index.ts web/vite.config.ts; do cmp -s "$C/try/$name" "$C/repo/$name" || stop "the patch does not give $name as it was tested"; done
find "$C/try" "$C/before" -maxdepth 0 -exec rm -rf {} +
AFTER=$(fingerprint)
[[ "$BEFORE" == "$AFTER" ]] || stop 'the repository changed while the gate ran'
find "$C/repo/node_modules" -maxdepth 0 -exec rm -rf {} +
printf '%s\n' "$W" "$S" "$R" > "$C/evidence/paths.txt"
(cd "$C" && find . -type f ! -path './evidence/v56a-results.sha256' -print0 | sort -z | xargs -0 sha256sum) > "$C/evidence/v56a-results.sha256"
say "the patch holds 23 files and applies to a fresh copy of the repository; the repository itself was not touched; node_modules was removed from the candidate"
printf 'GHOST V56A THE LAUNCHPAD AND THE SERVICE TOGETHER PASSED -- ON A LOCAL VALIDATOR WITH TEST KEYS. NOTHING WAS DEPLOYED.\n'
printf 'Read %s/TOGETHER.md: section 2 says what was added, section 3 what the run shows, section 4 what it does not show, section 5 what is not built, section 6 what is yours to decide.\n' "$C"
printf 'The patch is %s/ghost-engine-v56a.patch. To put it into your repository, when you have read it:  cd %s && patch -p1 < %s/ghost-engine-v56a.patch\n' "$C" "$R" "$C"
printf 'The independent audit, the ceremony and a rehearsal on a real network remain OPEN. Never deploy.\n'
