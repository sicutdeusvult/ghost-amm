#!/usr/bin/env bash
# GHOST V56B: THE FLOWS OF THE PAGE, ON A LEDGER. LOCAL TEST ONLY. Nothing is deployed, and no key of yours is used.
#
# What this gate does. It takes a copy of the launchpad's repository, never the repository itself, and adds to
# the copy everything V56B added, and with it what a page needs to sign: the mint of a launch and the shielded
# pool's own account for its token, this site's routes as a page asks them, and three flows from beginning to
# end: a launch (three transactions), a purchase (one public order whose limit is taken from the estimate), and
# a creator asking for her fees. The page gets its buttons for them. Then it runs everything V56B ran, and after
# it something new, on a third local ledger:
#   - that ledger is the one the run of V54B started with but for one switch: its shielded pool lets anybody add
#     a token, as the pool's own tooling sets a pool up. The gate makes the two starting accounts that differ and
#     checks that nothing else does;
#   - the flows run there with the engine's service beside them: a wallet the run gave no market launches a
#     token from nothing; two wallets buy, one that holds a shielded keypair and one that holds only what a
#     wallet extension gives a page; the service fills both; an order with no tolerance is left alone; the
#     creator asks for her fees and is paid; a second launch is taken up again from its token;
#   - what the service shows of the market after each fill is held against the launchpad's own arithmetic;
#   - then the gate looks for itself: the circuit tool verifies again every application proof the service made,
#     and the validator is asked for every transaction the flows sent, instruction by instruction, for every
#     transaction the service's wallet paid for, and for the accounts the launches left.
# On the first ledger, whose pool has the switch off, the same launch must be refused before anything is signed.
# On your machine the pool program is the released one and the service proves with your local prover, as in the
# run of V54B. The launchpad's code makes no proof here: the service makes them all.
# What it leaves: the copy, the logs, the service's two work folders, and one patch file with everything it added
# and changed. That patch holds all of V56B's and takes its place. The gate changes nothing outside its own new
# folder and the build cache of the workspace: its three ledgers are in that folder, and the validator and the
# service are stopped when the gate ends, however it ends.
#
# What it needs: what V56B needed. Node.js 22.13 or newer with npm; the launchpad's packages; the pinned Agave
# 4.3.2 solana-test-validator the run V54B was made on; cargo and rustup with the toolchain 1.98.1; the
# workspace's own cargo folder; and the local shielded pool prover running on 127.0.0.1:3001 with the four ring
# proving keys. This gate starts no prover and downloads no key. It runs no browser.
#
# What it does not show, and what is not built: see FLOWS.md in the candidate, sections 4 and 5.
#
# Usage:  bash ghost-launchpad-v56b-flows.sh <workspace> <passed V54B candidate> <launchpad repository>
set -euo pipefail
export LC_ALL=C
say(){ printf 'GHOST V56B %s\n' "$*"; }
stop(){ printf 'V56B stopped: %s\n' "$*" >&2; exit 1; }
# No step of this gate may end it without saying why. One that does is named here, with its line.
trap 'printf "V56B stopped: a step of the gate failed and did not say why (line %s: %s). Paste this line back.\n" "$LINENO" "${BASH_COMMAND:0:200}" >&2' ERR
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
  for ledger in ledger ledger-service ledger-flows; do
    if [[ -n "$C" && -d "$C/$ledger" ]]; then find "$C/$ledger" -mindepth 1 -maxdepth 1 ! -name genesis.bin -exec rm -rf {} + 2>/dev/null || true; fi
  done
  if [[ -n "$C" && -d "$C/home" ]]; then find "$C/home" -maxdepth 0 -exec rm -rf {} + 2>/dev/null || true; fi
}
trap leave EXIT
trap 'printf "V56B stopped: it was told to end\n" >&2; exit 130' INT TERM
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
py - <<'V56B_PROVER' || stop 'the local prover is not ready for this gate: the line above says why. Nothing was made.'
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
print('GHOST V56B the prover lists the four ring proving keys with the pinned digests')
V56B_PROVER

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
for name in shared/src/ghost-engine/profile.ts shared/src/ghost-engine/doors.ts shared/src/ghost-engine/order.ts shared/src/ghost-engine/instructions.ts shared/src/ghost-engine/draw.ts shared/src/ghost-engine/index.ts server/src/ghost-engine.ts web/ghost-engine.html web/src/ghost-engine.ts web/src/ghost-engine.css web/src/pages/ghost-engine.ts docs/GHOST_ENGINE.md tests/ghost-engine-run.ts tests/ghost-engine-profile.test.ts tests/ghost-engine-doors.test.ts tests/ghost-engine-order.test.ts tests/ghost-engine-http.test.ts tests/ghost-engine-web.test.ts tests/ghost-engine-instructions.test.ts tests/ghost-engine-ledger.test.ts tests/ghost-engine-service.test.ts shared/src/ghost-engine/mint.ts shared/src/ghost-engine/site.ts shared/src/ghost-engine/flows.ts web/src/ghost-engine-wallet.ts tests/ghost-engine-pool.ts tests/ghost-engine-stand.ts tests/ghost-engine-mint.test.ts tests/ghost-engine-flows.test.ts tests/ghost-engine-launch.test.ts; do [[ ! -e "$R/$name" ]] || stop "the repository already has $name: this gate adds it, and does not overwrite"; done
fingerprint(){ (cd "$R" && { find shared server web tests docs -path web/dist -prune -o -type f -print0 2>/dev/null; printf '%s\0' package.json package-lock.json; } | sort -z | xargs -0 sha256sum | sha256sum | cut -c1-64); }
BEFORE=$(fingerprint)

C=$(mktemp -d "$W/launchpad-v56b.XXXXXX"); mkdir -p "$C/evidence" "$C/repo"
say "candidate: $C"
# The copy: everything but what is installed, built or secret. No .env file is ever read or copied.
(cd "$R" && tar cf - --exclude=./node_modules --exclude=./.git --exclude=./build --exclude=./web/dist --exclude='./.env*' --exclude='./*.log' .) | (cd "$C/repo" && tar xf -) || stop 'the repository could not be copied'
if find "$C/repo" -maxdepth 2 -name '.env*' | grep -q .; then stop 'a .env file was copied: it must not be'; fi
(cd "$C/repo" && find . -type f -print0 | sort -z | xargs -0 sha256sum) > "$C/evidence/repository-as-copied.sha256" || stop 'the copy of the repository could not be listed'
say "the repository was copied without node_modules, .git, build output and .env files: $(wc -l < "$C/evidence/repository-as-copied.sha256") files"

# ---- what this gate adds
mkdir -p "$C/repo/shared/src/ghost-engine"
cat > "$C/repo/shared/src/ghost-engine/profile.ts" <<'V56B_FILE_00'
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
V56B_FILE_00
mkdir -p "$C/repo/shared/src/ghost-engine"
cat > "$C/repo/shared/src/ghost-engine/doors.ts" <<'V56B_FILE_01'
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
V56B_FILE_01
mkdir -p "$C/repo/shared/src/ghost-engine"
cat > "$C/repo/shared/src/ghost-engine/order.ts" <<'V56B_FILE_02'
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
V56B_FILE_02
mkdir -p "$C/repo/shared/src/ghost-engine"
cat > "$C/repo/shared/src/ghost-engine/instructions.ts" <<'V56B_FILE_03'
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
V56B_FILE_03
mkdir -p "$C/repo/shared/src/ghost-engine"
cat > "$C/repo/shared/src/ghost-engine/draw.ts" <<'V56B_FILE_04'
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
V56B_FILE_04
mkdir -p "$C/repo/shared/src/ghost-engine"
cat > "$C/repo/shared/src/ghost-engine/index.ts" <<'V56B_FILE_05'
/**
 * The GHOST engine, for the launchpad: the arithmetic of a market, the doors
 * of the service that runs the markets, the orders a wallet can make, the
 * instructions and transactions that carry them, the mint of a launch, this
 * site's own routes to the service, and what a wallet does from beginning to
 * end: a launch, a purchase, a creator asking for her fees.
 */
export * from './profile.js';
export * from './doors.js';
export * from './order.js';
export * from './instructions.js';
export * from './draw.js';
export * from './mint.js';
export * from './site.js';
export * from './flows.js';
V56B_FILE_05
mkdir -p "$C/repo/server/src"
cat > "$C/repo/server/src/ghost-engine.ts" <<'V56B_FILE_06'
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
V56B_FILE_06
mkdir -p "$C/repo/web"
cat > "$C/repo/web/ghost-engine.html" <<'V56B_FILE_07'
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
<section class="section" aria-labelledby="engine-orders-title"><div class="section-head"><div><span class="eyebrow">06 / KEPT IN THIS BROWSER</span><h2 id="engine-orders-title">Orders you made here</h2></div><p id="engine-orders-state">None.</p></div>
<ul class="engine-orders" id="engine-orders"></ul>
<p class="hint">An order that is not filled by its last slot can be paid back to you. That needs a proof from your wallet, which this page does not make yet: what is kept here is what it will need. It stays in this browser and nowhere else.</p></section>
</main><!--#footer--></div><script type="module" src="/src/pages/ghost-engine.ts"></script></body></html>
V56B_FILE_07
mkdir -p "$C/repo/web/src"
cat > "$C/repo/web/src/ghost-engine.ts" <<'V56B_FILE_08'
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
import { FlowError } from '../../shared/src/ghost-engine/flows.js';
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
V56B_FILE_08
mkdir -p "$C/repo/web/src"
cat > "$C/repo/web/src/ghost-engine.css" <<'V56B_FILE_09'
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
V56B_FILE_09
mkdir -p "$C/repo/web/src/pages"
cat > "$C/repo/web/src/pages/ghost-engine.ts" <<'V56B_FILE_10'
import '../ghost-engine.css';
import { type Address, address } from '@solana/kit';
import { type LaunchForm, type LaunchStep, FlowError, askForFees, buy, launch, launchFormProblem } from '../../../shared/src/ghost-engine/flows.js';
import type { FeeTierBps } from '../../../shared/src/ghost-engine/profile.js';
import { engineLedger, engineWallet } from '../ghost-engine-wallet.js';
import {
  EngineUnavailable, TOKEN_DECIMALS, estimate, goodForWords, keepOrder, keptOrders, limitOfOneToken, phaseWords, priceOfOneToken, showMarket, site, typed, units, whyNot,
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

/** The orders the unlocked wallet made in this browser. */
async function paintOrders(): Promise<void> {
  const list = byId('engine-orders');
  const session = await getSession().catch(() => null);
  const orders = session ? keptOrders(localStorage, session.address) : [];
  list.replaceChildren(
    ...orders.map((order) => {
      const item = document.createElement('li');
      item.textContent = `${units(BigInt(order.lamports), 9)} SOL for ${order.mint}, at most ${limitOfOneToken(BigInt(order.limit))} SOL a token, good until slot ${order.lastSlot}`;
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

// The header's wallet panel asks before it changes the wallet under this page, and tells it afterwards: what is kept
// here is kept for each wallet by itself, and an estimate was made for nobody in particular.
watchWallet({ busy: () => working, changed: () => paintOrders() });
void paintOrders();
V56B_FILE_10
mkdir -p "$C/repo/docs"
cat > "$C/repo/docs/GHOST_ENGINE.md" <<'V56B_FILE_11'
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
| `shared/src/ghost-engine/draw.ts` | What a wallet draws at random for an order or a creation: blindings, salts, tags, a nonce, the seed of a mint. |
| `shared/src/ghost-engine/mint.ts` | The mint of a launch as the GHOST program wants it, as four instructions its creator alone signs, and the instruction of the pool that creates the pool's own account for a token. |
| `shared/src/ghost-engine/site.ts` | A client of this site's own routes to the engine, for a page and for tests. It reads every answer and takes none on trust. |
| `shared/src/ghost-engine/flows.ts` | What a wallet does from beginning to end, without a browser in it: a launch (three transactions), a purchase (one public order, its limit taken from the estimate), a creator asking for her fees. |
| `server/src/ghost-engine.ts` | What this site passes on to the public: `/api/ghost-engine/market/:mint`, `/quote/:mint`, `/opening/:mint`, `/register`, `/claim`, `/profile`, and `/config`, which says which program and which two shielded addresses the engine is. Never the service's status, never a turn. |
| `web/src/ghost-engine-wallet.ts` | The wallet that is unlocked in a tab and the ledger behind this site's relay, as the flows take them. One code path for this site's own wallet and for a wallet extension. |
| `web/ghost-engine.html`, `web/src/pages/ghost-engine.ts` | The page: a market as the engine shows it, an estimate, and three things that sign: a launch, a purchase, and a creator asking for her fees. It keeps the orders a wallet made in the browser's own storage. |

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
shielded address with the service (`POST /api/ghost-engine/register`) before she asks for her share. A launch
through `flows.ts` does it unasked.

And the flows themselves, on a third ledger (`tests/ghost-engine-launch.test.ts`). That ledger is the one the run
starts with but for one switch: its pool lets anybody add a token, as the pool's own tooling sets a pool up
(`tests/ghost-engine-pool.ts` changes that one byte of the pool's configuration and adds the counter the pool
numbers its tokens with). On it the flows a page runs are run with the service beside them:

- a wallet the run gave no market launches a token from nothing, in three transactions: afterwards nobody can
  mint, the whole supply is in the pool's own account for the token, which the launch created, and the market is
  shown at 30 SOL;
- a wallet that holds a shielded keypair, as this site's own wallet does, buys; and a wallet that holds only
  what a wallet extension gives a page, keys derived from one signature, buys. The limit of each order is this
  site's estimate and a tolerance. The service fills both, and what it shows afterwards is what `profile.ts`
  computes. The two kinds of wallet come to the same keys: the same address, the same order byte for byte;
- an order with no tolerance is left alone, because the market's true price is above its limit, and the price
  does not move;
- the creator asks for her fees and the service pays them;
- a second launch is taken up again from its token, by its creator and by nobody else.

On the first ledger, whose pool has the switch off, the same launch is refused before anything is signed.

On paper (`tests/ghost-engine-mint.test.ts`, `tests/ghost-engine-flows.test.ts`): the four instructions of a mint
byte for byte where the token program fixes them; the pool's instruction with the accounts the pool reads; the
three mints, the pool's accounts and the pool's switch read from what the run starts with; and every way a flow
ends when a ledger refuses a transaction, fails it, or never confirms it, and when this site has no opening
yet, hands out one that came too late, or hands out one that asks for a signature that is not the creator's.

The page itself was pressed by a browser once, where this was written and not by any test here: a headless
Chrome on the page served by `vite`, with this site's own wallet made in the tab, on a local ledger with the
service. A launch, an estimate, an order, the service's fill and the creator's fees went through. No test in
this repository runs a browser, and no wallet extension has signed anything of this yet.

The run was made with the pool's Rust SDK, version 0.10.0. What is built here is built with the JavaScript SDK
this repository pins, `@heliuslabs/spr` 0.9.0-alpha. That the two agree on every one of those bytes is what
these tests show. Six things come from the SDK's `internal` module, which may change without notice: the codec
of a deposit into a ring, the hash of bytes as the pool's circuits take it, the nullifier key that is nobody's,
and for the accounts of a deposit into a ring `depositAccounts`, `depositLayout` and `ringAuthAddress`. The SDK
is pinned to one exact version, and the tests fail if any of the six moves.

## What is not here

- **Orders from shielded notes, and selling.** Both need a proof of the pool from the wallet. The JavaScript SDK
  has the functions; they need the pool's prover, which was not reachable where this was written. Nothing here
  builds one. The page says so where somebody chooses to sell.
- **Paying an order back.** A maker whose order lapsed builds that transaction herself, with a proof of the
  refund relation. Nothing here makes that proof. Until it does, the lamports of an order that was not filled
  stay in its note: the page keeps what paying it back will need in the browser's own storage, and the page
  must not be offered for real funds before the way back exists.
- **Seeing what was bought.** What an order buys is paid to the buyer's shielded address as a note. Finding
  that note needs the wallet to read the pool through the pool's indexer for this ring, which is not connected
  here. The page shows the market's price moving and nothing of the buyer's own notes.
- **The pool's number for a token, in the engine's service.** In the encrypted part of a note a token is
  written as a small number. The pool's SDK takes the number the pool's registry gave the token. The engine's
  service, as it was built for these tests, takes the first byte of the mint's address, which agrees with the
  registry for the engine's own test tokens and not for a token launched here. Openings, public orders, fills
  and fee payments do not use the number. But a wallet that reads its notes with the pool's SDK does not
  recognise the tokens the service paid it, and the service does not read an order made of shielded notes by
  such a wallet. The service has to take the registry's number before either can be built. That is a change of
  the engine, not of this repository.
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
GHOST_ENGINE_RUN=/path/to/suite-v54b.XXXXXX npm test -- tests/ghost-engine   # all of it but the ledger
```

The ledger test also needs `GHOST_ENGINE_LEDGER`, the address of a local validator that was started anew from
that run's accounts and programs. The test with the service needs such a validator too, and the service built
from the run's sources (`GHOST_ENGINE_SERVICE`), a copy of the run's folder of the market relation
(`GHOST_ENGINE_RELATION`), a folder for the service's work (`GHOST_ENGINE_SERVICE_HOME`), and the pool's prover
running where the engine's runs expect it. The launch test needs the same service and relation, a folder of its
own (`GHOST_ENGINE_LAUNCH_HOME`), and a third validator (`GHOST_ENGINE_OPEN_LEDGER`) started from the run's
accounts with the pool's switch on:

```bash
cp -r /path/to/suite-v54b.XXXXXX/genesis/validator-accounts /path/to/accounts
GHOST_ENGINE_RUN=/path/to/suite-v54b.XXXXXX npx tsx tests/ghost-engine-pool.ts /path/to/accounts
```

The gate that delivered this code builds and starts all of it and stops it again; its script shows the
commands.
V56B_FILE_11
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-run.ts" <<'V56B_FILE_12'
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

/** An account the run's ledger starts with. */
export interface StartingAccount {
  readonly address: Uint8Array;
  readonly owner: Uint8Array;
  readonly lamports: bigint;
  readonly data: Uint8Array;
}

/** The accounts the run's ledger starts with, as the run wrote them down: the pool's, the wallets', the three mints'. */
export function startingAccounts(): StartingAccount[] {
  return readFileSync(join(run(), 'genesis', 'accounts.tsv'), 'utf8').split('\n').filter(Boolean).map((line) => {
    const f = line.split('\t');
    return { address: unhex(f[0] ?? ''), owner: unhex(f[1] ?? ''), lamports: BigInt(f[2] ?? '0'), data: f[3] === '-' ? new Uint8Array() : unhex(f[3] ?? '') };
  });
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
V56B_FILE_12
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-profile.test.ts" <<'V56B_FILE_13'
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
V56B_FILE_13
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-doors.test.ts" <<'V56B_FILE_14'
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
V56B_FILE_14
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-order.test.ts" <<'V56B_FILE_15'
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
V56B_FILE_15
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-http.test.ts" <<'V56B_FILE_16'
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
V56B_FILE_16
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-web.test.ts" <<'V56B_FILE_17'
/** What the engine's page does with numbers and addresses: whole numbers in, text out, nothing through a float. */
import { describe, expect, it } from 'vitest';
import { FlowError } from '../shared/src/ghost-engine/flows.js';
import { EngineUnavailable } from '../shared/src/ghost-engine/site.js';
import { type KeptOrder, goodForWords, keepOrder, keptOrders, lamportsPerToken, limitOfOneToken, mintHex, phaseWords, priceOfOneToken, typed, units, whyNot } from '../web/src/ghost-engine.js';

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
});
V56B_FILE_17
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-instructions.test.ts" <<'V56B_FILE_18'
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
V56B_FILE_18
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-ledger.test.ts" <<'V56B_FILE_19'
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
V56B_FILE_19
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-service.test.ts" <<'V56B_FILE_20'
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
V56B_FILE_20
mkdir -p "$C/repo/shared/src/ghost-engine"
cat > "$C/repo/shared/src/ghost-engine/mint.ts" <<'V56B_FILE_21'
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
import { getProtocolConfigAddress, getSplAssetVaultAddress } from '@heliuslabs/spr/addresses';
import { getCreateSplInterfaceInstructionAsync } from '@heliuslabs/spr/instructions';
import { decodeProtocolConfig } from '@heliuslabs/spr/interface';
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
V56B_FILE_21
mkdir -p "$C/repo/shared/src/ghost-engine"
cat > "$C/repo/shared/src/ghost-engine/site.ts" <<'V56B_FILE_22'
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
V56B_FILE_22
mkdir -p "$C/repo/shared/src/ghost-engine"
cat > "$C/repo/shared/src/ghost-engine/flows.ts" <<'V56B_FILE_23'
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
 * order paid from shielded notes, a sale, and having an order paid back that
 * was not filled.
 */
import type { Address, Instruction, Transaction } from '@solana/kit';
import { type Bytes32, type ShieldedAddress, type ViewingKey, type X25519PublicKey, bytes32 } from '@heliuslabs/spr/keypair';
import { type Lifetime, composeV1, priorityFeeFor } from '../tx.js';
import { drawBlinding, drawCreationNote, drawMintSeed, drawNonce, drawSalt, drawViewTag } from './draw.js';
import { COMPUTE_UNITS, DEFAULT_MICRO_LAMPORTS_PER_UNIT, doorInstruction, marketCreationInstructions, publicOrderInstruction } from './instructions.js';
import { MINT_BYTES, anybodyMayAddATokenToThePool, launchMintInstructions, poolAccountAddress, poolAccountInstruction, poolConfigAddress, readLaunchMint } from './mint.js';
import { type DepositKey, type DepositKeys, type OrderTerms, marketAddress, orderHash } from './order.js';
import { FEE_TIERS_BPS, type FeeTierBps, type Side } from './profile.js';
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
  | 'NO_KEYS';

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
 * filled by its last slot can be paid back, which this file does not do.
 */
export async function buy(wallet: EngineWallet, ledger: EngineLedger, site: EngineSite, config: EngineConfig, mint: Address, lamports: bigint, options: BuyOptions): Promise<Bought> {
  if (options.goodForSlots <= 0n || options.goodForSlots > 1_000_000n) throw new FlowError('BAD_FORM', 'order', 'An order is good for a number of slots.');
  const estimate = await site.quote(mint, 'buy', lamports);
  if (!estimate.quoted) throw new FlowError('NOT_QUOTED', 'order', 'No order of this size can be filled at this market right now.', estimate.why);
  if ((await ledger.balance(wallet.address)) < lamports + ORDER_FEES) throw new FlowError('NOT_ENOUGH_SOL', 'order', 'This wallet does not hold what the order holds and its fees.');
  const terms: OrderTerms = { side: 'buy', limit: limitWithTolerance('buy', estimate.price, options.toleranceBps), lastSlot: (await ledger.slot()) + options.goodForSlots, nonce: drawNonce(), pay: wallet.shielded };
  const commitment = orderHash(terms);
  const blinding = drawBlinding();
  const order = await publicOrderInstruction(config.program, wallet.address, await wallet.depositKeys([commitment]), {
    market: await marketAddress(config.program, mint, config.service.viewingPublicKey.toBytes()),
    terms,
    lamports,
    blinding,
    salt: drawSalt(),
    viewTag: drawViewTag(),
  });
  const landed = await land(wallet, ledger, 'order', [order.instruction], COMPUTE_UNITS.deposit, options);
  return { ...landed, orderHash: order.built.orderHash, terms, lamports, blinding, estimate };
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
V56B_FILE_23
mkdir -p "$C/repo/web/src"
cat > "$C/repo/web/src/ghost-engine-wallet.ts" <<'V56B_FILE_24'
/**
 * The wallet and the ledger of a page, as the GHOST engine's flows take them.
 *
 * The flows know no browser (`shared/src/ghost-engine/flows.ts`). This file
 * hands them the wallet that is unlocked in this tab, whichever kind it is,
 * and the ledger as this site's own relay passes it on. A wallet's keys for
 * a deposit are asked of the pool's SDK, which holds them for the site's own
 * wallet and for a wallet extension alike.
 */
import { initializePoseidon } from '@heliuslabs/spr/keypair';
import { PublicKey } from '@solana/web3.js';
import { type EngineLedger, type EngineWallet, derivedDepositKeys } from '../../shared/src/ghost-engine/flows.js';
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
  };
}

/** The ledger, through this site's relay, for the engine's flows. */
export function engineLedger(): EngineLedger {
  const node = connection();
  const raw = (transaction: Parameters<EngineLedger['send']>[0]): Uint8Array => base64ToBytes(wireBase64(transaction));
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
  };
}
V56B_FILE_24
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-pool.ts" <<'V56B_FILE_25'
/**
 * A shielded pool that lets anybody add a token, for a local ledger.
 *
 * The pool takes a token in once it holds an account of its own for it,
 * which an instruction of the pool creates. Who may send that instruction is
 * a switch in the pool's configuration. The ledger a run of the engine starts
 * with has the switch off, and the pool's accounts for its three tokens are
 * there from the start: a launch from nothing is not possible on it.
 *
 * This file makes the two accounts that change that, from the run's own: the
 * pool's configuration with the one switch on, and the counter the pool
 * numbers its tokens with, as the pool's authority would have created it.
 * Nothing else of the run's starting ledger is touched. The switch being on
 * is what the pool's own tooling sets when a pool is created: "governance
 * admits trees and rings, anyone may create an SPL interface".
 *
 * Run as a program, it writes the two accounts into a folder of account
 * files for `solana-test-validator --account-dir`, in place of the run's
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
import { type StartingAccount, hex, same, startingAccounts } from './ghost-engine-run.js';

/** Where the switch is in the 166 bytes of the pool's configuration: after its first byte, five addresses and two other switches. */
export const SWITCH_AT = 163;
/** The counter as the pool's authority creates it: its first byte says what it is, and the next token gets the number 2. */
const COUNTER = Uint8Array.of(6, 0, 0, 0, 0, 0, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0);
/** What an account of 16 bytes must hold to stay. */
const COUNTER_LAMPORTS = 1_002_240n;

/** The two accounts of a pool that lets anybody add a token, made from the accounts a run's ledger starts with. */
export async function openPool(start: readonly StartingAccount[] = startingAccounts()): Promise<{ readonly config: StartingAccount; readonly counter: StartingAccount }> {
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
  if (decodeSplAssetCounter(COUNTER).nextId !== 2n) throw new Error('the counter is not what the pool\'s SDK reads as a new one');
  const counter = new Uint8Array(encode.encode(await getSplAssetCounterAddress()));
  if (start.some((account) => same(account.address, counter))) throw new Error('the run starts with a counter of the pool\'s tokens already');
  return { config: { ...closed, data }, counter: { address: counter, owner: closed.owner, lamports: COUNTER_LAMPORTS, data: COUNTER } };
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
  const { config, counter } = await openPool();
  const [configFile, counterFile] = [accountFile(config), accountFile(counter)];
  if (!existsSync(join(folder, configFile.name))) throw new Error('the folder does not hold the configuration of the pool');
  const before = JSON.parse(readFileSync(join(folder, configFile.name), 'utf8')) as { account: { data: [string, string] } };
  const closed = startingAccounts().find((account) => same(account.address, config.address));
  if (!closed || before.account.data[0] !== Buffer.from(closed.data).toString('base64')) throw new Error('the configuration in the folder is not the run\'s');
  if (existsSync(join(folder, counterFile.name))) throw new Error('the folder holds a counter of the pool\'s tokens already');
  writeFileSync(join(folder, configFile.name), configFile.text);
  writeFileSync(join(folder, counterFile.name), counterFile.text);
  console.log(`pool: the configuration ${configFile.name.slice(0, -5)} now lets anybody add a token (byte ${SWITCH_AT}: 0 -> 1, nothing else), and the counter ${counterFile.name.slice(0, -5)} is there (${hex(counter.data)})`);
}
V56B_FILE_25
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-stand.ts" <<'V56B_FILE_26'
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
  createKeyPairSignerFromPrivateKeyBytes, createSolanaRpc, getAddressDecoder, getAddressEncoder, getBase64EncodedWireTransaction, getSignatureFromTransaction, signBytes,
} from '@solana/kit';
import { ShieldedKeypair, SigningKey, bytes32, ed25519DerivationMessage, initializePoseidon } from '@heliuslabs/spr/keypair';
import { LocalShieldedKeys } from '@heliuslabs/spr/transaction';
import express from 'express';
import { ghostEngineRouter } from '../server/src/ghost-engine.js';
import { RateLimiter } from '../server/src/http.js';
import { type GhostDoors, ghostDoors } from '../shared/src/ghost-engine/doors.js';
import { type EngineLedger, type EngineWallet, derivedDepositKeys } from '../shared/src/ghost-engine/flows.js';
import { ghostTransaction } from '../shared/src/ghost-engine/instructions.js';
import { type EngineConfig, type EngineSite, engineSite } from '../shared/src/ghost-engine/site.js';
import { addSignature } from '../shared/src/signing.js';
import { decompileMessage } from '../shared/src/tx.js';
import { hex, roles, serviceSeed, transaction, walletSeeds } from './ghost-engine-run.js';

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
  /** A folder the stand may fill: the service's work, and what it says. */
  readonly home: string;
  /** How the service shows a market: in steps of so many slots, rounded down to so many digits. */
  readonly stepSlots: number;
  readonly digits: number;
  /** A file every transaction the stand saw confirmed is written to: what it was, its signature, its slot. */
  readonly record?: string | undefined;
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

/** A local validator, as the engine's flows take a ledger. */
export function ledgerAt(url: string): EngineLedger {
  const rpc = createSolanaRpc(url);
  return {
    lifetime: async () => (await rpc.getLatestBlockhash({ commitment: 'confirmed' }).send()).value,
    async send(signed: Transaction) {
      await rpc.sendTransaction(getBase64EncodedWireTransaction(signed), { encoding: 'base64', preflightCommitment: 'confirmed' }).send();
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
  // step and the digits of what it shows, and no indexer: on a ledger this young the first tree of spent notes
  // is the ledger's.
  mkdirSync(join(options.home, 'work'), { recursive: true });
  copyFileSync(join(options.run, 'fixtures', 'master.txt'), join(options.home, 'master.txt'));
  chmodSync(join(options.home, 'master.txt'), 0o600);
  const platform = keypair(walletSeeds()['platform'] ?? new Uint8Array(32)).shieldedAddress();
  const service = keypair(serviceSeed()).shieldedAddress();
  const says = openSync(join(options.home, 'service.stderr.txt'), 'a');
  const child: ChildProcess = spawn(
    options.service,
    [join(options.home, 'master.txt'), hex(platform.toBytes()), join(options.run, 'tools', 'xark'), options.relation, join(options.home, 'work'), LEAST_FEE.toString(), options.ledger, first.toString(), '100', '127.0.0.1:0', '0', options.stepSlots.toString(), options.digits.toString(), '-'],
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
        };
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
V56B_FILE_26
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-mint.test.ts" <<'V56B_FILE_27'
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
    const { config, counter } = await openPool(start);
    expect(anybodyMayAddATokenToThePool(config.data)).toBe(true);
    const differ = Array.from(config.data, (b, i) => (b === closed?.data[i] ? -1 : i)).filter((i) => i >= 0);
    expect(differ).toEqual([163]);
    expect([hex(config.address), hex(config.owner), config.lamports]).toEqual([hex(closed?.address ?? at), hex(closed?.owner ?? at), closed?.lamports]);
    // The counter the pool numbers its tokens with: where the pool's SDK looks for it, the pool's, new.
    expect(hex(counter.address)).toBe(hex(bytesOf(await getSplAssetCounterAddress())));
    expect([hex(counter.owner), hex(counter.data)]).toEqual([hex(closed?.owner ?? at), '06000000000000000200000000000000']);
    expect(start.some((a) => same(a.address, counter.address))).toBe(false);
  });
});

if (!RUN) describe('a mint and the pool, against what a run of the engine starts with', () => {
  it.skip(NO_RUN, () => {});
});
V56B_FILE_27
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-flows.test.ts" <<'V56B_FILE_28'
/**
 * What a wallet does at the GHOST engine, on paper: a launch, a purchase, a
 * creator asking for her fees, each with a ledger and a site that answer as
 * this file tells them to. What the flows send is taken apart and read; what
 * they do when a ledger refuses, fails, or never confirms is held to what
 * they say they do. The same flows run on a real ledger, with the engine's
 * service, in `ghost-engine-launch.test.ts`.
 */
import { ShieldedKeypair, SigningKey, bytes32, ed25519DerivationMessage, initializePoseidon } from '@heliuslabs/spr/keypair';
import { LocalShieldedKeys } from '@heliuslabs/spr/transaction';
import { type Address, type Blockhash, type Transaction, createKeyPairSignerFromPrivateKeyBytes, getAddressDecoder, getAddressEncoder, getSignatureFromTransaction, signBytes } from '@solana/kit';
import { beforeAll, describe, expect, it } from 'vitest';
import type { DoorInstruction } from '../shared/src/ghost-engine/doors.js';
import {
  type EngineLedger, type EngineWallet, type LaunchStep, FlowError, askForFees, buy, derivedDepositKeys, land, launch, launchCost, launchFormProblem, limitWithTolerance, openMarket,
} from '../shared/src/ghost-engine/flows.js';
import { COMPUTE_UNITS, SYSTEM_PROGRAM, TOKEN_PROGRAM, publicOrderInstruction } from '../shared/src/ghost-engine/instructions.js';
import { launchMintAddress, poolAccountAddress, poolConfigAddress } from '../shared/src/ghost-engine/mint.js';
import { marketAddress, orderHash } from '../shared/src/ghost-engine/order.js';
import { SUPPLY } from '../shared/src/ghost-engine/profile.js';
import { type EngineConfig, type EngineSite, EngineUnavailable, type Estimate, type Opening } from '../shared/src/ghost-engine/site.js';
import { addSignature } from '../shared/src/signing.js';
import { decompileMessage, messageBytesOf } from '../shared/src/tx.js';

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
}

function ledgerThat(told: Told = {}) {
  const sent: Transaction[] = [];
  const asked = new Map<string, number>();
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
    balance: async () => told.lamports ?? 1_000_000_000_000n,
    rent: async (bytes) => BigInt((128 + bytes) * 6_960),
  };
  /** What was sent, each transaction as its instructions: the program of each, and its data. */
  const read = () => sent.map((t) => decompileMessage(messageBytesOf(t)).instructions.map((i) => ({ program: i.programAddress, data: Array.from(i.data ?? []), accounts: (i.accounts ?? []).map((a) => a.address) })));
  return { ledger, sent, read, resent: () => resent, units: () => sent.map((t) => decompileMessage(messageBytesOf(t)).computeUnitLimit) };
}

async function walletOf(n: number): Promise<EngineWallet & { signed(): number }> {
  const signer = await createKeyPairSignerFromPrivateKeyBytes(new Uint8Array(32).fill(n));
  const keys = keypair(n);
  let signed = 0;
  return {
    address: signer.address,
    shielded: keys.shieldedAddress(),
    depositKeys: derivedDepositKeys(LocalShieldedKeys.fromKeypair(keys)),
    sign(transaction) {
      signed += 1;
      return addSignature(signer, transaction);
    },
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
    expect(done.terms).toEqual({ side: 'buy', limit: 33_770n, lastSlot: 5_750n, nonce: done.terms.nonce, pay: wallet.shielded });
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
V56B_FILE_28
mkdir -p "$C/repo/tests"
cat > "$C/repo/tests/ghost-engine-launch.test.ts" <<'V56B_FILE_29'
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
 *   - a second launch is taken up again from its token.
 *
 * What the service shows after each fill is held against this repository's
 * own arithmetic. The service makes the proofs; nothing here does. It runs
 * only where `GHOST_ENGINE_RUN` names the run, `GHOST_ENGINE_OPEN_LEDGER` a
 * validator started anew from it with that one switch on,
 * `GHOST_ENGINE_SERVICE` the service's program, `GHOST_ENGINE_RELATION` a
 * copy of the run's market relation, and `GHOST_ENGINE_LAUNCH_HOME` a folder
 * this test may fill. Where `GHOST_ENGINE_LEDGER_RECORD` names a file, every
 * transaction the flows sent is written to it.
 */
import { decodeSplAssetCounter, decodeSplAssetRegistry } from '@heliuslabs/spr/interface';
import { getSplAssetCounterAddress, getSplAssetRegistryAddress } from '@heliuslabs/spr/addresses';
import type { Address } from '@solana/kit';
import { afterAll, describe, expect, it } from 'vitest';
import { type Bought, type EngineWallet, type Launched, FlowError, askForFees, buy, land, launch, launchCost, limitWithTolerance, openMarket } from '../shared/src/ghost-engine/flows.js';
import { COMPUTE_UNITS } from '../shared/src/ghost-engine/instructions.js';
import { MINT_BYTES, anybodyMayAddATokenToThePool, launchMintInstructions, poolAccountAddress, poolAccountInstruction, poolConfigAddress, readLaunchMint } from '../shared/src/ghost-engine/mint.js';
import { type MarketState, type Phase, START_VALUATION, SUPPLY, fill, openingState, quoteOfView, roundedDown, valuationOf } from '../shared/src/ghost-engine/profile.js';
import { drawMintSeed } from '../shared/src/ghost-engine/draw.js';
import { RUN } from './ghost-engine-run.js';
import { LEAST_FEE, type Stand, standUp } from './ghost-engine-stand.js';

const LEDGER: string | undefined = process.env['GHOST_ENGINE_OPEN_LEDGER'] || undefined;
const SERVICE: string | undefined = process.env['GHOST_ENGINE_SERVICE'] || undefined;
const RELATION: string | undefined = process.env['GHOST_ENGINE_RELATION'] || undefined;
const HOME: string | undefined = process.env['GHOST_ENGINE_LAUNCH_HOME'] || undefined;
const ALL = Boolean(RUN && LEDGER && SERVICE && RELATION && HOME);
const NOT_ALL = 'the run, a validator started from it whose pool lets anybody add a token, the service built from it, a copy of its market relation and a folder for the service are not all named';

const SOL = 1_000_000_000n;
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
  const count = { launches: 0, orders: 0, fills: 0, left: 0, claims: 0 };
  const facts = { cost: 0n, tokenUnits: 0n, marketUnits: 0n, openingUnits: 0n };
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
    stand = await standUp({ run: RUN ?? '', ledger: LEDGER ?? '', service: SERVICE ?? '', relation: RELATION ?? '', home: HOME ?? '', stepSlots: STEP_SLOTS, digits: DIGITS, record: process.env['GHOST_ENGINE_LEDGER_RECORD'] || undefined });
    const config = await stand.data(await poolConfigAddress());
    expect(config && anybodyMayAddATokenToThePool(config)).toBe(true);
    expect(decodeSplAssetCounter((await stand.data(await getSplAssetCounterAddress())) ?? new Uint8Array()).nextId).toBe(2n);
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
    // The pool numbered the token: the first it was ever asked to take in on this ledger.
    const entry = decodeSplAssetRegistry((await s.data(await getSplAssetRegistryAddress(launched.mint))) ?? new Uint8Array());
    expect([entry.mint, entry.assetId]).toEqual([launched.mint, 2n]);
    expect(decodeSplAssetCounter((await s.data(await getSplAssetCounterAddress())) ?? new Uint8Array()).nextId).toBe(3n);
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

  /** A purchase through the flow, then a turn of the service, which fills it. */
  const purchase = async (s: Stand, wallet: EngineWallet, name: string, lamports: bigint): Promise<Bought> => {
    if (!launched) throw new Error('nothing was launched');
    // What this site says the purchase would get is what this repository computes from what is shown.
    const view = viewOf(state);
    expect(await shown(s, launched.mint, (v) => v === view.valuation)).toBe(view.valuation);
    const own = quoteOfView(view, BPS, 'buy', lamports, LEAST_FEE);
    expect(own.quoted).toBe(true);
    const done = await buy(wallet, s.ledger, s.site, s.config, launched.mint, lamports, { toleranceBps: 300, goodForSlots: 750n });
    await s.seen(name, done.signature);
    count.orders += 1;
    if (!own.quoted) return done;
    expect(done.estimate).toEqual(own);
    expect(done.terms.limit).toBe(limitWithTolerance('buy', own.price, 300));
    expect(done.terms.pay).toBe(wallet.shielded);
    // The fill is made from the market as it is, and the limit is far enough from the estimate for it.
    const filled = fill(state, BPS, 'buy', lamports, done.terms.limit);
    expect(filled, 'the true price is within the limit').not.toBeNull();
    if (!filled) return done;
    const turn = await s.operator.work();
    expect(turn, 'what the service said of its turn').toMatch(/(^| )delivered=fill-/);
    count.fills += 1;
    state = filled.next;
    expect(await shown(s, launched.mint, (v) => v !== view.valuation)).toBe(viewOf(state).valuation);
    return done;
  };

  it('fills the purchase of a wallet of this site\'s own kind: the limit is the estimate and a tolerance', async () => {
    const s = cameAfter(2);
    await purchase(s, s.wallet('bob', 'own'), 'order_of_bob', 2n * SOL);
    reached = 3;
  }, 600_000);

  it('fills the purchase of a wallet that holds only what a wallet extension gives a page: keys derived from one signature', async () => {
    const s = cameAfter(3);
    const carol = s.wallet('carol', 'extension');
    // The same person either way: the keys derived from her wallet's signature are the keys of her shielded keypair.
    expect(carol.shielded.toBytes()).toEqual(s.wallet('carol', 'own').shielded.toBytes());
    await purchase(s, carol, 'order_of_carol', SOL / 2n);
    expect(valuationOf(state)).toBeGreaterThan(START_VALUATION);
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
    const done = await buy(s.wallet('stranger', 'own'), s.ledger, s.site, s.config, launched.mint, lamports, { toleranceBps: 0, goodForSlots: 750n });
    await s.seen('order_left_alone', done.signature);
    count.orders += 1;
    expect(done.terms.limit).toBe(own.price);
    const turn = await s.operator.work();
    expect(turn, 'what the service said of its turn').not.toMatch(/delivered=/);
    count.left += 1;
    const status = await s.operator.status();
    expect([status.markets, status.open, status.orders]).toEqual([1n, 1n, 1n]);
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
    reached = 6;
  }, 600_000);

  it('takes a launch up again from its token, and opens nothing twice', async () => {
    const s = cameAfter(6);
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
    expect(decodeSplAssetRegistry((await s.data(await getSplAssetRegistryAddress(made.mint))) ?? new Uint8Array()).assetId).toBe(3n);
    expect(amountOf(await s.data(await poolAccountAddress(made.mint)))).toBe(SUPPLY);
    expect(await shown(s, made.mint, (v) => v !== null)).toBe(START_VALUATION);
    // A market that is open is not opened again, whoever asks.
    const again = await openMarket(creator, s.ledger, s.site, made.mint).catch((error: unknown) => error);
    expect(again).toBeInstanceOf(FlowError);
    expect((again as FlowError).code).toBe('NOT_OPENED');
    const status = await s.operator.status();
    expect([status.markets, status.open, status.orders]).toEqual([2n, 2n, 1n]);
    console.log(`flows: ${s.sent()} transactions confirmed on the local validator, none failed: 2 launches from nothing (a token in 5 instructions, a market with its supply in 2, an opening; the second taken up from its token), ${count.orders} public orders (${count.fills} filled, one by a wallet of each kind; ${count.left} left alone because the market's true price was above its limit), ${count.claims} fee ledger paid; a launch cost its creator ${facts.cost} lamports; of the units it asked for it used ${facts.tokenUnits} of ${COMPUTE_UNITS.mint + COMPUTE_UNITS.poolAccount} for the token, ${facts.marketUnits} of ${COMPUTE_UNITS.createMarket + COMPUTE_UNITS.deposit} for the market and its supply, ${facts.openingUnits} of ${COMPUTE_UNITS.opening} for the opening`);
    reached = 7;
  }, 600_000);
});

if (!ALL) describe('a launch from nothing, a purchase and a creator\'s fees, on a ledger', () => {
  it.skip(NOT_ALL, () => {});
});
V56B_FILE_29
(cd "$C/repo" && sha256sum -c --quiet - <<'V56B_PINS'
4e957c5454c66612c42e3377621a3b012732d7703dee27d748a71f0ce1edf06e  shared/src/ghost-engine/profile.ts
96045f5bb4af469663de4512e9f05add5418809301efa5b5f66299365092c2ad  shared/src/ghost-engine/doors.ts
e04c4677dce754a34145ac641a15102484305063b7059897cf12aada0b8fe13f  shared/src/ghost-engine/order.ts
4c553548ff1866520e5975cd4e82073e50e76c641c96f22975481c889461ab26  shared/src/ghost-engine/instructions.ts
7626356594900cf9fe08f8949741e5b73cb59250d325617057f725c7fcc54d8c  shared/src/ghost-engine/draw.ts
e813de4f2974eec76e6f600c4772bcc69bafb753397dfd4d3cb239f589417726  shared/src/ghost-engine/index.ts
a7f7b734c996df7851fda8811b6b7ce6ebfbd710772c9556b1e4b338da673b86  server/src/ghost-engine.ts
2df5cefe0c6682237b042692954a53d440246db36aafe4323c194f41ec889248  web/ghost-engine.html
f005dcbc61c913a3d51e5ad09bb2d93e5b6b41d978bdbb13b74b0df1295b316d  web/src/ghost-engine.ts
3d8bb69ea47edd9ec1b07eb338d64b703549ac22b7237f12ac68ba40f9b41b4e  web/src/ghost-engine.css
aa7e0e8e337b6d8a1dc11463aec70087839708cdb284f62dc5c740f64f5e4215  web/src/pages/ghost-engine.ts
699e99661276e0440e5cd603093f36451b2928e09680011935adccd7a7fc7a73  docs/GHOST_ENGINE.md
1e222b4d1dc046594e0abcf08cbf530f2beff9f5534597729b48362fa9623191  tests/ghost-engine-run.ts
96f665e185b51bbabeb29b98af8bfcb4ba2c9e5bd185592ea28a447bfdf64280  tests/ghost-engine-profile.test.ts
e215aae31d08fdf623724a7fe6077e050cf3c3017dd2794f9f62eb3ac85d3654  tests/ghost-engine-doors.test.ts
3cbfacfd60c1c0f55d43d535447db2f2c337ccc6844d2d5f847f2d555450b4e0  tests/ghost-engine-order.test.ts
0d75ada77e49a17779207c0f8f61a2abd1ed0087bbbbd1dbb88e5af450930407  tests/ghost-engine-http.test.ts
0e336c107a08dbe9dea8cd01333adc2a0ba34fad22cff7819a3370b4d293c2f5  tests/ghost-engine-web.test.ts
e42bf4762c62c5d79d8b28e3dd66769c7bf79bad496ff7367fd544ec2944f1da  tests/ghost-engine-instructions.test.ts
59253b681e5396e9d1ccc132fed49dc66acadecd1b966161d4637c9fa3965aed  tests/ghost-engine-ledger.test.ts
7614ddb75cd9cbca941841eab8304bed27a831a4528a11c552bb5533d2b352db  tests/ghost-engine-service.test.ts
6df8d86cf39c3ad1eae029859d9446ceeda2c35fc34e256a3e6dd0fadd1f4d40  shared/src/ghost-engine/mint.ts
c38e08e7d6338a29fad59ee92e11366108a2f0f3d72fadbb337c179e32fa49b9  shared/src/ghost-engine/site.ts
492afbe46104ca6dc6a0c844a8db411d63f4e7d3780bdd3b63131c83f6874064  shared/src/ghost-engine/flows.ts
75771d919a37e6e57fc6182832577cca6f5fd0745abd19fa1921fe9ebeda4345  web/src/ghost-engine-wallet.ts
ddb2bdbcd1fb1e9a4176a0a659e06c59924b940c3dee52852bfbcb4d077a5993  tests/ghost-engine-pool.ts
15a405ee968ac86c6ea038722c5658131f84359b8f886116264c86f99f44e781  tests/ghost-engine-stand.ts
993ecc4947ce6dbca26843e65b1a63b6521bbc2f50094ae4c83359789562b7e4  tests/ghost-engine-mint.test.ts
dd25b8dacbd04f008d8cc76681cb0d6c993fe0100c5156990e8e60c0f6d6779e  tests/ghost-engine-flows.test.ts
bea0a6f58d912b6a67acaa19f5ba5ad3476abc522a7724eb65eac9b37e2b31b6  tests/ghost-engine-launch.test.ts
V56B_PINS
) || stop 'a file this gate wrote is not the one it pins'
cp "$C/repo/docs/GHOST_ENGINE.md" "$C/GHOST_ENGINE.md"
cat > "$C/FLOWS.md" <<'V56B_NOTES'
# V56B: the flows of the page, on a ledger

LOCAL TEST ONLY. Nothing is deployed. The only keys that sign are the run's test wallets and the service's test
key, and what they sign goes to validators on this machine that this gate starts and stops.

## 1. What this gate is

V56A showed that the launchpad's code and your service can take a market the whole public way: create, open,
buy, be filled, pay the creator. It did so with single instructions, put together by a test, for a token that
was on the ledger from the start.

This gate is what a page needs on top of that. A launch from nothing, a purchase and a fee claim are now three
flows, each from its first step to its last, and the page has buttons that run them. The gate runs the same
flows on a ledger, with your service beside them.

It takes the place of V56A. It runs everything V56A ran, and its patch holds everything that one's patch held.

The gate never writes to your repository. It works on a copy inside its own folder and leaves a patch. Its
three ledgers and the service's work are in that folder. The validator and the service are stopped when the
gate ends, however it ends. It runs no browser.

## 2. What was added since V56A

Nine new files, and fourteen of V56A's changed. With V56A's: 30 new files, and five lines in two of yours (one
comment line more than before, which names the three new settings).

`ge/` stands for `ghost-engine`.

| File | What it is |
|---|---|
| `shared/src/ge/mint.ts` (new) | The mint of a launch, and the pool's own account for a token |
| `shared/src/ge/site.ts` (new) | Your site's routes to the engine, as a page asks them |
| `shared/src/ge/flows.ts` (new) | A launch, a purchase, a fee claim, from beginning to end. No browser in it |
| `web/src/ghost-engine-wallet.ts` (new) | The wallet of a tab and the ledger behind your relay, for the flows |
| `tests/ghost-engine-pool.ts`, `-stand.ts` (new) | Helpers: the third ledger's two accounts; service and site |
| `tests/ghost-engine-mint`, `-flows`, `-launch.test.ts` (new) | On paper, on paper, and on the third ledger |
| `web/ghost-engine.html`, `web/src/pages/ghost-engine.ts` | The page: an order, a launch, the fees, kept orders |
| `server/src/ghost-engine.ts` | One route more, `/config`. Openings are counted by themselves |
| `shared/src/ge/order.ts`, `instructions.ts` | They take a wallet's keys in either form (see below) |
| `docs/GHOST_ENGINE.md` and the rest | Describe and test what is new |

**A launch is three transactions, each signed by the creator alone.**

1. The token: the mint, the whole supply, and the pool's own account for it. Five instructions.
2. The market and the deposit of its supply, in one transaction: both or neither.
3. The opening. Your service proves it, the creator sends it.

In V56A the creation and the deposit were two transactions. Sent apart, a creation whose deposit failed would
leave a market nobody can open, and a mint that can make no other market. Sent together that cannot happen.

**A purchase is one transaction.** Its limit is your site's estimate plus a tolerance the buyer picks.

**Three settings more** tell a wallet what the engine is: `GHOST_ENGINE_PROGRAM`,
`GHOST_ENGINE_SERVICE_ADDRESS` and `GHOST_ENGINE_PLATFORM_ADDRESS`. All three are public. Without them the page
shows a market and sends nothing.

## 3. What the run shows

Everything V56A showed, again: the tests on paper (72 now), the 21 transactions on the first ledger, and the
market of V56A with your service on the second.

**New: the flows on a third ledger.**

| What the flows do | What is checked |
|---|---|
| A wallet the run gave no market launches a token from nothing | Nobody can mint; the pool holds the supply |
| | The market is open and shown at 30 SOL |
| A wallet with a shielded keypair buys for 2 SOL | Your service fills it; the price is the launchpad's own |
| A wallet with only what an extension gives a page buys | The same |
| An order with no tolerance | Your service leaves it alone; the price does not move |
| The creator asks for her fees | Your service pays them |
| A second launch that stopped after its token is taken up | By its creator. Another wallet is refused |

Then the gate looks for itself, without the tests:

- the circuit tool verifies again each of the five application proofs the service left (two openings, two
  fills, one payment);
- the validator is asked for each of the eleven transactions by its signature, and each is read instruction by
  instruction: the five of a token, the two of a market with its supply, the one of an opening and of an order;
- the validator is asked for the accounts the two launches left: both mints final, both supplies whole in the
  pool's own accounts, nothing kept by a creator, the pool's numbers for the two tokens;
- the validator is asked for everything the service's wallet paid for: three transactions, 31,500 lamports.

**On the first ledger a launch is refused before anything is signed.** That ledger's pool does not let just
anybody add a token. The flow reads that before it sends anything, so no mint is left over.

A launch cost its creator about 0.0147 SOL in my sandbox; the run prints the exact figure. Nearly all of it is
what the five accounts it creates must hold.

### What this showed that you should know

**1. The pool has to let a launch add its token.** The pool takes a token in once it holds an account of its own
for it, created by an instruction of the pool, once for each mint. Who may send that instruction is a switch in
the pool's configuration. Where it is off, only Helius' own authority can, and an open launchpad is not
possible. Helius' own setup tooling turns it on by default. Your launchpad's `npm run doctor` reads the switch
on mainnet and says which it is. The engine's own runs never needed it: their three tokens had those accounts
from the start, and their pool has the switch off. So the third ledger of this gate is the run's with that one
switch on, and the gate checks that nothing else differs.

**2. Both kinds of wallet come to the same keys.** Your own wallet holds a shielded keypair. A wallet extension
gives a page one signature, and the pool's SDK derives the keys from it. For the same Solana key these are the
same keys: the same shielded address, the same order byte for byte. The flows use one code path for both.

**3. "Filled at the true price or not at all" needs a tolerance.** What your service shows is rounded down, by
up to one part in a hundred. An order whose limit is the estimate itself is usually not filled, and the run
shows one that is not. The page offers 1, 3, 5 and 10 percent, and 3 by default. A higher limit costs the
buyer nothing by itself: the fill is at the true price.

**4. An order that is not filled keeps its lamports until it is paid back.** Paying back needs a proof, and
nothing in the launchpad makes one yet. The page keeps what it will need in the browser's own storage. Until
the way back exists, the buy button must not be offered for real funds.

**5. An opening is good for about 13 seconds.** Your own wallet signs at once. A wallet extension asks its
owner first, and a slow answer misses the opening. The flow then asks for a new one, up to three times.

**6. Your site counts openings by themselves now.** Each visitor may ask for six a minute, and tell the service
six things a minute. Before, both shared one count of six, and a launch followed by a fee claim came close.

**7. Your service numbers a token its own way, and a launched token shows it.** In the encrypted part of a note
a token is written as a small number. The pool's SDK takes the number the pool's registry gave the token: 2 for
the first one launched here. Your service takes the first byte of the mint's address. The engine's own test
tokens were made so that the two agree. For a launched token they do not.

Nothing in this gate depends on that number. Openings, public orders, fills and fee payments went through. In my
sandbox so did two markets whose mints begin with the same byte, and one whose mint begins with SOL's number.
Two things that come next do depend on it:

- a wallet that reads its notes with the pool's SDK will not recognise the tokens your service paid it;
- your service will not read an order made of shielded notes by such a wallet.

Nothing is lost by it: what a note is worth is bound to the mint itself, and the number is only how the note
names the mint to its reader. But until it is changed, no standard wallet can see what it bought.

This gate does not test it. I read it in the service's source (`host/src/core.rs`, `mint_of`) and in the SDK.
It is the engine's to change, not the launchpad's: the service has to take the number from the pool's registry.
That is the first thing of the next stage, and it needs a gate of the engine on your machine.

### The page, pressed by a browser

Not part of this gate, and not on your machine: in my sandbox a headless Chrome opened the page as `vite`
serves it, made a wallet of your site's own kind in the tab, and pressed the buttons on a local ledger with the
service. The launch, the estimate, the order, the fill and the fee claim went through. Two pictures of it came
with this gate.

## 4. What it does not show

- **A browser on your machine, and a wallet extension.** The gate runs the flows from a script. No extension
  has signed any of this.
- **Your server as a whole.** The tests run your routes to the engine and nothing else of `server/src/index.ts`.
  The four settings were never read from a real `.env`.
- **What a trader was paid.** The check is the price. Reading the note needs the wallet to find its notes, and
  with the service as it is the pool's SDK would not recognise the note (7 in section 3).
- **A sale, an order from shielded notes, a refund.** They need a proof from the wallet.
- **A market that completes its curve.** Small purchases only.
- **A service that runs by itself.** Whoever runs it asks it for each turn, as in V56A.
- **The switch on mainnet.** I cannot read it from here. `npm run doctor` can.
- **The units of an opening with the released pool program.** A launch asks for 100,000, 260,000 and 500,000
  units. Against the released pool program, in my sandbox, the token used 19,332 and the market with its supply
  76,786. The opening carries a proof my sandbox cannot make. The run prints what each used on your machine.
- **A real network, real funds.** As before: test keys, local validators.

## 5. What is not built

- **The pool's number for a token, in your service** (7 in section 3). An engine change, and it comes first.
- **Paying an order back, a sale, an order from shielded notes, finding one's notes.** All need the pool's
  prover and indexer from JavaScript. This is the next stage. Its first step on the launchpad's side is to try
  the JavaScript SDK against your local prover.
- **A list of the engine's markets.** The page shows the market of a token address somebody types.
- **Your listings, and a real network.** As before.

## 6. What is yours to decide

New with this gate:

1. The tolerance the page offers, and its default. Now 1, 3, 5, 10 percent, and 3.
2. For how long an order is good. Now about one minute, five minutes or an hour, and five minutes by default.
3. Whether the buy button waits for the refund. I say it must, for anything but a local test.

From before, and still open:

4. Who proves a refund: the maker in her browser, or the service for her.
5. Where the listings are, for the change to "$PRV only".
6. Whether the page `/ghost-engine` goes public now, with its "test stage" label.
7. The step and the digits of the shown price. I suggested 150 slots and three digits.
8. The letter to Helius. Add the question about the pool's switch, unless `npm run doctor` answers it.

And whether this patch goes into your repository. Read it first. It replaces the patch of V56A.

## 7. What is in the candidate

- `repo/`: the copy of your repository with the new files in it, without `node_modules`, `.git`, build output
  and `.env` files. No `.env` file was read or copied.
- `ghost-engine-v56b.patch`: everything that was added and changed, 32 files. It was applied to a second fresh
  copy of your repository and gave exactly the files that were tested.
- `GHOST_ENGINE.md`: the document the patch adds to `docs/`.
- `host/`, `circuit/`, `refund/`, `bin/ghost-service`: the sources of the service, copied from the run, the
  build of the market relation, and the service as it was built here and run.
- `service/`, `launch/`: the service's work folder on the second ledger and on the third, each with its
  journal, its record of the ledger, its application proofs and `service.stderr.txt`. `master.txt` in each is
  the run's test master secret, which is no secret.
- `accounts-open-pool/`: the starting accounts of the third ledger.
- `evidence/tests-against-the-run.*`, `tests-on-the-ledger.*`, `tests-with-the-service.*`,
  `tests-of-the-flows.*`: the four test runs, each by name, as text and as the report the gate reads.
- `evidence/ledger-transactions.tsv`, `service-transactions.tsv`, `launch-transactions.tsv`: what was sent to
  each ledger, by signature.
- `evidence/open-pool.txt`: what the helper said when it made the two accounts.
- `evidence/verify-service-*.txt`, `verify-launch-*.txt`: the circuit tool on each proof of the service.
- `evidence/build-service.txt`: the build of the service.
- `evidence/ledger.*`, `ledger-service.*`, `ledger-flows.*`: each validator, what it said, and the genesis of
  its ledger. The ledgers themselves were removed again but for their genesis files.
- `evidence/tests-whole-suite.*`, `typecheck-node.txt`, `typecheck-web.txt`, `web-build.txt`: your own checks.
- `evidence/repository-as-copied.sha256`: every file of the copy before anything was added.
- `evidence/v56b-results.sha256`: seals the candidate.
V56B_NOTES
cat > "$C/DO_NOT_DEPLOY.txt" <<'NOTICE'
TEST ONLY. The launchpad's client of the GHOST engine, its transactions, its flows for a page, and all of it together with the engine's service: code and tests added to a copy of the launchpad's repository, held against a run of the engine gate V54B that was made on a local validator with seeded test keys, sent to local validators this gate starts itself and stops again, and run beside the engine's service, which this gate builds from that run's sources and stops again. Nothing here was deployed. The only transactions that are signed here are signed with the run's test wallets, which anybody can rebuild, and by the service with the key its test master secret makes, which is no secret; they go to a validator on this machine that listens on this machine only. None of the run's keys may be used for anything else, and none of it belongs in the repository. The tests show that the launchpad's code builds the bytes and names the accounts the engine's run sent, that a validator with the run's programs takes the launchpad's transactions as it took the run's, that the launchpad's code and the service together create, open and trade a market on a local ledger, with the service making every proof, and that the flows a page of the launchpad runs launch a token from nothing, buy and ask for a creator's fees on a local ledger whose pool lets anybody add a token. They do not show an order from shielded notes, a sale, a refund, a market that completes its curve, a browser or a wallet extension, a service that runs unattended or on a real network, or anything about real funds: none of that is built or shown here. An order that is not filled keeps its lamports until it is paid back, and nothing here pays one back. The program id of the tests is 32 bytes nobody holds a key for. The proofs are made with test keys anybody can forge. No independent review has looked at the engine or at this code. No real funds, no public RPC, no deployment. Do not upload the run's fixtures, snapshots or work folders.
NOTICE

# ---- the five lines it adds to two files of the repository, in three places: each where the file has the line it follows, once
py - "$C/repo" <<'V56B_EDITS' || stop 'a line this gate changes in a file of the repository could not be added: the message above says which. Your repository may have moved on since this gate was written.'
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
    print(f'GHOST V56B {name}: {len(add)} line(s) added after "{after.strip()[:70]}"')
V56B_EDITS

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
report_says(){ py - "$@" <<'V56B_REPORT'
import json, os, sys
report, repo, files_wanted, tests_wanted, must = sys.argv[1], os.path.realpath(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]), sys.argv[5:]
def stop(why):
    print(f'GHOST V56B the report of the test runner: {why}', file=sys.stderr); sys.exit(1)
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
print(f'GHOST V56B the test runner reports {len(files)} test file(s) and {len(tests)} tests: all passed, none skipped; the {len(must)} named tests are among them')
V56B_REPORT
}
(cd "$C/repo" && GHOST_ENGINE_RUN="$S" "${VITEST[@]}" --reporter=verbose --reporter=json --outputFile.json="$C/evidence/tests-against-the-run.json" tests/ghost-engine-profile.test.ts tests/ghost-engine-doors.test.ts tests/ghost-engine-order.test.ts tests/ghost-engine-http.test.ts tests/ghost-engine-web.test.ts tests/ghost-engine-instructions.test.ts tests/ghost-engine-mint.test.ts tests/ghost-engine-flows.test.ts) > "$C/evidence/tests-against-the-run.txt" 2>&1 || { show "$C/evidence/tests-against-the-run.txt" ' × |FAIL|Error'; stop 'a test of the engine client failed against the run'; }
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
)
report_says "$C/evidence/tests-against-the-run.json" "$C/repo" 8 72 "${MUST[@]}" || stop 'the tests against the run: the report of the test runner does not say what this gate needs. The line above says what is missing.'
plain "$C/evidence/tests-against-the-run.txt" | grep -E '^(doors|profile): ' > "$C/evidence/counted-against-the-run.txt" || stop 'the tests did not say how much of the run they held the code against'
grep -q '^doors: ' "$C/evidence/counted-against-the-run.txt" || stop 'the test of the doors did not say how many questions of the run it sent'
grep -q '^profile: ' "$C/evidence/counted-against-the-run.txt" || stop 'the test of the quotes did not say how many quotes of the run it computed'
sed 's/^/GHOST V56B /' "$C/evidence/counted-against-the-run.txt"
say "on paper: the 72 tests pass against the run of the engine, none skipped. Every instruction of the run that the launchpad builds is built with the run's accounts"

# ---- the service, built here from the sources of the run
# The sources are the run's own, which its seal covers: the common code, the service's client for a node, its
# front door, the service, and the two relations the common code includes. The crates they need are the ones the
# engine gate built in this workspace: only these sources are compiled, and nothing is downloaded. The relation
# folder is copied with its build, because the service makes its application proofs in it.
mkdir -p "$C/bin"
[[ -s "$S/host/Cargo.toml" && -s "$S/host/Cargo.lock" && -s "$S/host/src/bin/ghost-service.rs" && -s "$S/circuit/src/lib.rs" && -s "$S/refund/src/lib.rs" && -x "$S/tools/xark" && -s "$S/fixtures/master.txt" ]] || stop 'the V54B candidate does not hold the sources of the service, the circuit tool and the test master secret'
(cd "$S" && tar cf - host/Cargo.toml host/Cargo.lock host/src circuit refund) | (cd "$C" && tar xf -) || stop 'the sources of the service could not be copied from the run'
[[ -s "$C/circuit/target/xark/ghost-amm-note-binding/pk.bin" && -s "$C/circuit/target/xark/ghost-amm-note-binding/vk.bin" ]] || stop 'the V54B candidate does not hold the build of the market relation with its test keys'
# The circuit tool builds a relation again before it proves in it, if it takes the build for older than what it
# was built from: a source the build lists that is newer than the build or gone, a source in the folder that is
# newer, or the tool itself being newer than the build. In the service's bare surroundings that build would fail,
# in the middle of a test, with nothing said about why. So it is looked for here, by the tool's own rule. It
# happens when the V54B candidate was copied or restored after its gate made it: its files then have other dates.
py - "$C/circuit" "$S/tools/xark" <<'V56B_CURRENT' || stop 'the build of the market relation in the V54B candidate would not be taken for current by the circuit tool: the line above says why. Run the gate V54B again and give this gate the candidate it makes.'
import os, sys
folder, tool = sys.argv[1], sys.argv[2]
build = os.path.join(folder, 'target', 'xark', 'ghost-amm-note-binding')
def no(why):
    print(f'GHOST V56B the market relation: {why}', file=sys.stderr); sys.exit(1)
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
V56B_CURRENT
say 'building the service from the sources of the run (only they are compiled: the crates they need are the ones the engine gate built here)'
(cd "$C/host" && local_run env CARGO_TARGET_DIR="$W/host/target" cargo build --release --locked --offline --bin ghost-service) > "$C/evidence/build-service.txt" 2>&1 || { tail -n 30 "$C/evidence/build-service.txt" >&2; stop 'the service did not build from the sources of the run (evidence/build-service.txt has all of it)'; }
# The file cargo leaves is the one of the package it built last under that name. That it built this one, here, is
# in what it said; the file is copied at once, and the copy is what runs.
grep -Fq "Compiling ghost-atomic-cpi-host v0.1.0 ($C/host)" "$C/evidence/build-service.txt" || stop 'cargo did not say that it compiled the service from the sources in this folder'
[[ -x "$W/host/target/release/ghost-service" ]] || stop 'the build left no service'
cp "$W/host/target/release/ghost-service" "$C/bin/ghost-service" || stop 'the service could not be copied into this folder'
say "the service is built: $(sha256sum "$C/bin/ghost-service" | cut -c1-16)... ($(wc -c < "$C/bin/ghost-service") bytes)"

# ---- the validator the run was made on: the binary that run recorded, and nothing found on PATH
mapfile -t VINFO < <(py - "$S/evidence/validator.json" "${GHOST_TEST_VALIDATOR:-}" <<'V56B_VALIDATOR'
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
V56B_VALIDATOR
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
# Starts the validator anew, on a ledger of its own in this gate's folder: the first argument is the name of
# that ledger. A second names the folder of starting accounts, where it is not the run's own, and a third says
# in words what those accounts are. When it returns, the validator answers at $LEDGER.
start_validator(){
  local name=$1 accounts=${2:-} what=${3:-}
  [[ -n "$accounts" ]] || accounts="$S/genesis/validator-accounts"
  [[ -n "$what" ]] || what="the run's"
  read -r RPC_PORT FAUCET_PORT GOSSIP_PORT DYNAMIC_LO DYNAMIC_HI GENESIS_MINT PROGRAM_IDS ACCOUNTS < <(py - "$S/genesis/programs.tsv" "$accounts" <<'V56B_PORTS'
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
V56B_PORTS
  ) || stop 'no block of free ports was found, or the run did not write down its programs as this gate expects'
  [[ "$RPC_PORT" =~ ^[0-9]+$ && "$FAUCET_PORT" =~ ^[0-9]+$ && "$GOSSIP_PORT" =~ ^[0-9]+$ && "$DYNAMIC_LO" =~ ^[0-9]+$ && "$DYNAMIC_HI" =~ ^[0-9]+$ && -n "$GENESIS_MINT" && "$ACCOUNTS" =~ ^[0-9]+$ ]] || stop 'no block of free ports was found'
  [[ "$PROGRAM_IDS" == "$SPP_ID,$TOKEN_ID,$APP_ID" ]] || stop 'the addresses of the three programs the run wrote down are not the ones this gate loads them at'
  mkdir -p "$C/home"
  say "starting the validator the run was made on (${VINFO[2]}), anew, from $what $ACCOUNTS starting accounts and the run's three programs; it listens on 127.0.0.1:$RPC_PORT only (ledger $C/$name)"
  env -i HOME="$C/home" PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb NO_PROXY=127.0.0.1,localhost \
    "$VALIDATOR" --ledger "$C/$name" --reset --quiet --bind-address 127.0.0.1 --rpc-port "$RPC_PORT" --faucet-port "$FAUCET_PORT" \
    --gossip-port "$GOSSIP_PORT" --dynamic-port-range "$DYNAMIC_LO-$DYNAMIC_HI" \
    --faucet-per-request-sol-cap 0 --faucet-per-time-sol-cap 0 --mint "$GENESIS_MINT" \
    --warp-slot 64 --ticks-per-slot 64 \
    --upgradeable-program "$SPP_ID" "$S/spp.so" none --upgradeable-program "$TOKEN_ID" "$S/token.so" none \
    --upgradeable-program "$APP_ID" "$S/sbf/ghost_atomic_cpi_gate.so" none \
    --account-dir "$accounts" > "$C/evidence/$name.validator.txt" 2>&1 &
  VPID=$!
  LEDGER="http://127.0.0.1:$RPC_PORT"
  py - "$LEDGER" "$VPID" > "$C/evidence/$name.txt" <<'V56B_READY' || { tail -n 20 "$C/evidence/$name.validator.txt" >&2; stop "the validator did not come up (its last lines are above; evidence/$name.validator.txt has all of them)"; }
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
V56B_READY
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
# statement it proves. The circuit tool verifies each one again, under the key of the market relation. Arguments:
# the folder of the service in the candidate, how many proofs of an opening, of a fill and of the payment of a
# fee ledger there must be, and those numbers in words.
proofs_of(){
  local folder=$1 want=$2 words=$3 p name proofs=0 opened=0 filled=0 claimed=0
  [[ -s "$C/$folder/work/journal.tsv" ]] || stop 'the service left no journal'
  [[ -z $(find "$C/$folder/work" -name '*.json' -print -quit) ]] || stop 'a witness was left in the work folder of the service'
  for p in "$C/$folder"/work/*.proof; do
    [[ -s "$p/proof.bin" && -s "$p/public_inputs.bin" ]] || stop "the service left a proof without its statement: $p"
    name=$(basename "$p" .proof)
    case "$name" in open-*) opened=$((opened + 1));; fill-*) filled=$((filled + 1));; claim-*) claimed=$((claimed + 1));; *) stop "the service left a proof of a kind this gate does not know: $name";; esac
    (cd "$C/circuit" && "$S/tools/xark" verify --proof "$p/proof.bin" --public-inputs "$p/public_inputs.bin") > "$C/evidence/verify-$folder-$name.txt" 2>&1 || stop "the circuit tool did not verify the proof $name (evidence/verify-$folder-$name.txt)"
    grep -Fq 'Proof verified' "$C/evidence/verify-$folder-$name.txt" || stop "the circuit tool did not report the proof $name as verified"
    proofs=$((proofs + 1))
  done
  [[ "$opened $filled $claimed" == "$want" ]] || stop "the service left $opened proofs of an opening, $filled of a fill and $claimed of a payment of a fee ledger, not $want"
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
sed 's/^/GHOST V56B /' "$C/evidence/counted-on-the-ledger.txt"
# The gate asks the validator itself: for every transaction the test wrote down, what the ledger holds under
# that signature, and whether it is the run's transaction of that name.
py - "$LEDGER" "$C/evidence/ledger-transactions.tsv" "$S/snapshots" <<'V56B_LEDGER' || stop 'what the validator holds is not what the test said it sent. The line above says what is not.'
import base64, json, sys, urllib.request
from pathlib import Path
url, record, snaps = sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3])
def stop(why):
    print(f'GHOST V56B the ledger: {why}', file=sys.stderr); sys.exit(1)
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
print(f"GHOST V56B the validator holds all {len(rows)} transactions, and each succeeded. Each is the run's transaction of its name in who pays, what it asks for and offers, its program, its accounts and its data: {built} with an instruction the launchpad's code built, {len(rows) - built} with one taken from the run. The three market accounts are the run's but for the slot each was created in")
V56B_LEDGER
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
sed 's/^/GHOST V56B /' "$C/evidence/counted-with-the-service.txt"
# Every application proof the service made is still in its work folder, with the statement it proves. The circuit
# tool verifies each one again, under the key of the market relation. No witness was left behind.
proofs_of service '1 2 1' 'an opening, two fills, the payment of a fee ledger'
# The gate asks the validator itself: for every transaction the launchpad's code sent, and for every transaction
# the service's wallet paid for.
py - "$LEDGER" "$C/evidence/service-transactions.tsv" "$S/snapshots" "$S/fixtures/roles.txt" <<'V56B_TOGETHER' || stop 'what the validator holds is not what the launchpad and the service are said to have done. The line above says what is not.'
import base64, json, sys, urllib.request
from pathlib import Path
url, record, snaps, roles_file = sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3]), Path(sys.argv[4])
def stop(why):
    print(f'GHOST V56B the ledger: {why}', file=sys.stderr); sys.exit(1)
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
print(f"GHOST V56B the validator holds the {len(rows)} transactions the launchpad's code sent, each succeeded and each is what it is said to be: the ring's two from the run, a creation, the deposit of a supply, the opening the service made, two public orders. The wallet of the service paid for 3 transactions, each a market door with its payload on that market, and each succeeded; they cost it {spent} lamports")
V56B_TOGETHER
end_validator ledger-service

# ---- the flows a page runs, on a third ledger whose pool lets anybody add a token
# The starting accounts are the run's own files but for two: the pool's configuration with its one switch on, and
# the counter the pool numbers its tokens with. The launchpad's own helper makes them; the gate then looks at
# the folder itself.
mkdir -p "$C/accounts-open-pool" "$C/launch"
cp "$S/genesis/validator-accounts/"*.json "$C/accounts-open-pool/" || stop 'the starting accounts of the run could not be copied'
(cd "$C/repo" && GHOST_ENGINE_RUN="$S" npx --no-install tsx tests/ghost-engine-pool.ts "$C/accounts-open-pool") > "$C/evidence/open-pool.txt" 2>&1 || { tail -n 20 "$C/evidence/open-pool.txt" >&2; stop 'the starting accounts of a pool that lets anybody add a token could not be made'; }
py - "$S/genesis/validator-accounts" "$C/accounts-open-pool" <<'V56B_OPEN' || stop "the starting accounts of the third ledger are not the run's but for the one switch and the counter. The line above says what is not."
import base64, json, os, sys
run, made = sys.argv[1], sys.argv[2]
def stop(why):
    print(f'GHOST V56B the starting accounts: {why}', file=sys.stderr); sys.exit(1)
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
if gone or len(new) != 1 or len(changed) != 1: stop(f'{len(new)} accounts were added, {len(gone)} taken away and {len(changed)} changed; one added and one changed are expected')
POOL = 'ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW'
owner, lamports, data = after[changed[0]]; was = before[changed[0]]
differ = [i for i in range(len(data)) if i >= len(was[2]) or data[i] != was[2][i]]
if owner != POOL or (owner, lamports) != was[:2] or len(data) != 166 or len(was[2]) != 166 or data[0] != 3 or differ != [163] or (was[2][163], data[163]) != (0, 1):
    stop('the account that was changed is not the configuration of the pool with its last switch turned on and nothing else')
owner, lamports, data = after[new[0]]
if owner != POOL or lamports != 1002240 or data != bytes([6, 0, 0, 0, 0, 0, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0]):
    stop('the account that was added is not a new counter of the pool for its tokens')
print(f"GHOST V56B the third ledger starts with the run's {len(before)} accounts but for two: in the pool's configuration {changed[0]} one byte is another (byte 163, 0 to 1: anybody may add a token), and the pool's counter for its tokens {new[0]} is there, new. Nothing else differs")
V56B_OPEN
start_validator ledger-flows "$C/accounts-open-pool" 'these'
: > "$C/evidence/launch-transactions.tsv"
(cd "$C/repo" && GHOST_ENGINE_RUN="$S" GHOST_ENGINE_OPEN_LEDGER="$LEDGER" GHOST_ENGINE_SERVICE="$C/bin/ghost-service" GHOST_ENGINE_RELATION="$C/circuit" GHOST_ENGINE_LAUNCH_HOME="$C/launch" GHOST_ENGINE_LEDGER_RECORD="$C/evidence/launch-transactions.tsv" NO_PROXY=127.0.0.1,localhost no_proxy=127.0.0.1,localhost "${VITEST[@]}" --reporter=verbose --reporter=json --outputFile.json="$C/evidence/tests-of-the-flows.json" tests/ghost-engine-launch.test.ts) > "$C/evidence/tests-of-the-flows.txt" 2>&1 || {
  show "$C/evidence/tests-of-the-flows.txt" ' × |FAIL|Error'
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
'tests/ghost-engine-launch.test.ts > a launch from nothing, a purchase and a creator'\''s fees, on a ledger > takes a launch up again from its token, and opens nothing twice'
)
report_says "$C/evidence/tests-of-the-flows.json" "$C/repo" 1 7 "${OF_THE_FLOWS[@]}" || stop 'the tests of the flows: the report of the test runner does not say what this gate needs. The line above says what is missing.'
plain "$C/evidence/tests-of-the-flows.txt" | grep -E '^flows: ' > "$C/evidence/counted-of-the-flows.txt" || stop 'the test of the flows did not say what was sent and what the service did'
sed 's/^/GHOST V56B /' "$C/evidence/counted-of-the-flows.txt"
proofs_of launch '2 2 1' 'two openings, two fills, the payment of a fee ledger'
# The gate asks the validator itself: for every transaction the flows sent, instruction by instruction, for every
# transaction the service's wallet paid for, and for the accounts the two launches left.
py - "$LEDGER" "$C/evidence/launch-transactions.tsv" "$S/snapshots" "$S/fixtures/roles.txt" "$S/genesis/validator-accounts" <<'V56B_FLOWS' || stop 'what the validator holds is not what the flows are said to have done. The line above says what is not.'
import base64, json, os, sys, urllib.request
from pathlib import Path
url, record, snaps, roles_file, start = sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3]), Path(sys.argv[4]), sys.argv[5]
def stop(why):
    print(f'GHOST V56B the ledger: {why}', file=sys.stderr); sys.exit(1)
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
WANT = ['registration', 'activation', 'token', 'market', 'opening', 'order_of_bob', 'order_of_carol', 'order_left_alone', 'token_of_the_second', 'market_of_the_second', 'opening_of_the_second']
rows = [l.split('\t') for l in record.read_text().splitlines() if l]
if [r[0] for r in rows] != WANT or any(len(r) != 3 for r in rows):
    stop(f'the record of what the flows sent is not their eleven transactions in their order: {[r[0] for r in rows]}')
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
# The pool numbered the two tokens, the first it was ever asked to take in on this ledger: 2 and 3, and the next is 4.
for which, at, number in ((mint, entry, 2), (mint2, entry2, 3)):
    owner, data = account(at, "entry of the pool for a token")
    if owner != POOL or len(data) != 48 or data[0] != 5 or data[8:40] != which or int.from_bytes(data[40:48], 'little') != number:
        stop(f"the pool's entry for a launched token does not name its mint and the number {number}")
owner, data = account(counter, "counter of the pool for its tokens")
if owner != POOL or data != bytes([6, 0, 0, 0, 0, 0, 0, 0, 4, 0, 0, 0, 0, 0, 0, 0]): stop("the pool's counter does not say that two tokens were added")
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
# What the service did: its wallet paid for three transactions, each a market door that carries its payload, on
# the first market, and each succeeded: two fills and the payment of the creator's fees. The order that was left
# alone got none. The two openings were paid for by the creators who sent them.
listed = call('getSignaturesForAddress', [b58(wallet['service']), {'commitment': 'confirmed', 'limit': 1000}]) or []
if len(listed) != 3 or any(x.get('err') is not None for x in listed): stop(f"the wallet of the service is named in {len(listed)} transactions, {sum(1 for x in listed if x.get('err') is not None)} of them failed; three that succeeded are expected")
paid = 0
for x in listed:
    t, fee = landed(x['signature'], 'a delivery of the service'); paid += fee
    if t['payer'] != wallet['service'] or len(t['instructions']) != 1 or t['instructions'][0]['program'] != GHOST or list(t['instructions'][0]['data'][:1]) != [24] or t['instructions'][0]['accounts'][0][0] != market:
        stop('a transaction of the service is not a market door with its payload on the market of the first launch')
balance = call('getBalance', [b58(wallet['service']), {'commitment': 'confirmed'}])['value']; spent = 400_000_000_000 - balance
if spent != 3 * 10_500 or paid != 3 * 5_500: stop(f'the three deliveries cost the wallet of the service {spent} lamports, {paid} of them fees of the ledger; 31500 and 16500 are expected')
print(f"GHOST V56B the validator holds the {len(rows)} transactions the flows sent, each succeeded and each is what it is said to be: the ring's two from the run; two launches, each a token in five instructions (its account, the mint, the creator's account, the whole supply, the pool's account for it), a market with its supply in two, and an opening; three public orders. Both mints are final, the pool's own accounts hold both supplies whole, and the pool numbered the tokens 2 and 3. The wallet of the service paid for 3 transactions, each a market door on the first market, and each succeeded; they cost it {spent} lamports")
V56B_FLOWS
end_validator ledger-flows

# ---- the launchpad's whole test suite, and its web build
(cd "$C/repo" && env -u GHOST_ENGINE_RUN "${VITEST[@]}" --reporter=default --reporter=json --outputFile.json="$C/evidence/tests-whole-suite.json") > "$C/evidence/tests-whole-suite.txt" 2>&1 || { show "$C/evidence/tests-whole-suite.txt" ' × |FAIL'; stop "a test of the launchpad's own suite failed with the new files in place (see evidence/tests-whole-suite.txt: if it fails in your repository without them too, it is not this gate's)"; }
py - "$C/evidence/tests-whole-suite.json" <<'V56B_WHOLE' || stop "the launchpad's whole suite: the report of the test runner does not say that it passed. The line above says what is missing."
import json, sys
try:
    r = json.load(open(sys.argv[1], encoding='utf-8'))
except (OSError, ValueError) as e:
    print(f'GHOST V56B the report of the test runner could not be read: {e}', file=sys.stderr); sys.exit(1)
files = r.get('testResults') or []; states = [a.get('status') for f in files for a in f.get('assertionResults') or []]
bad = [f.get('name') for f in files if f.get('status') not in ('passed', 'skipped', 'pending')]
if not states or bad or 'failed' in states or r.get('success') is not True:
    print(f'GHOST V56B the report of the test runner: {len(files)} test files, {states.count("failed")} tests failed, files that did not pass: {bad[:5]}', file=sys.stderr); sys.exit(1)
print(f'GHOST V56B the whole suite of the launchpad: {len(files)} test files, {states.count("passed")} tests passed, {len(states) - states.count("passed")} skipped, none failed')
V56B_WHOLE
(cd "$C/repo" && npx --no-install vite build --config web/vite.config.ts) > "$C/evidence/web-build.txt" 2>&1 || { tail -n 20 "$C/evidence/web-build.txt" >&2; stop 'the web build failed'; }
[[ -s "$C/repo/web/dist/ghost-engine.html" ]] || stop 'the web build has no page ghost-engine.html'
find "$C/repo/web/dist" -maxdepth 0 -exec rm -rf {} +
say 'the web build has the new page (the build output was removed again)'

# ---- the patch: everything this gate added and changed, against the repository as it was copied
mkdir -p "$C/before"
(cd "$R" && tar cf - server/src/index.ts web/vite.config.ts) | (cd "$C/before" && tar xf -) || stop 'the files this gate changes could not be read from the repository'
(cd "$C" && { for name in server/src/index.ts web/vite.config.ts; do diff -u --label "a/$name" --label "b/$name" "before/$name" "repo/$name" || true; done; for name in shared/src/ghost-engine/profile.ts shared/src/ghost-engine/doors.ts shared/src/ghost-engine/order.ts shared/src/ghost-engine/instructions.ts shared/src/ghost-engine/draw.ts shared/src/ghost-engine/index.ts server/src/ghost-engine.ts web/ghost-engine.html web/src/ghost-engine.ts web/src/ghost-engine.css web/src/pages/ghost-engine.ts docs/GHOST_ENGINE.md tests/ghost-engine-run.ts tests/ghost-engine-profile.test.ts tests/ghost-engine-doors.test.ts tests/ghost-engine-order.test.ts tests/ghost-engine-http.test.ts tests/ghost-engine-web.test.ts tests/ghost-engine-instructions.test.ts tests/ghost-engine-ledger.test.ts tests/ghost-engine-service.test.ts shared/src/ghost-engine/mint.ts shared/src/ghost-engine/site.ts shared/src/ghost-engine/flows.ts web/src/ghost-engine-wallet.ts tests/ghost-engine-pool.ts tests/ghost-engine-stand.ts tests/ghost-engine-mint.test.ts tests/ghost-engine-flows.test.ts tests/ghost-engine-launch.test.ts; do diff -u --label /dev/null --label "b/$name" /dev/null "repo/$name" || true; done; }) > "$C/ghost-engine-v56b.patch"
[[ $(grep -c '^+++ b/' "$C/ghost-engine-v56b.patch") == 32 ]] || stop 'the patch does not hold every file this gate added or changed'
# The patch applies to the repository as it is: tried on a second copy, never on the repository.
mkdir "$C/try"; (cd "$R" && tar cf - --exclude=./node_modules --exclude=./.git --exclude=./build --exclude=./web/dist --exclude='./.env*' .) | (cd "$C/try" && tar xf -) || stop 'the repository could not be copied a second time'
(cd "$C/try" && patch -p1 --quiet < "$C/ghost-engine-v56b.patch") || stop 'the patch does not apply to a fresh copy of the repository'
for name in shared/src/ghost-engine/profile.ts shared/src/ghost-engine/doors.ts shared/src/ghost-engine/order.ts shared/src/ghost-engine/instructions.ts shared/src/ghost-engine/draw.ts shared/src/ghost-engine/index.ts server/src/ghost-engine.ts web/ghost-engine.html web/src/ghost-engine.ts web/src/ghost-engine.css web/src/pages/ghost-engine.ts docs/GHOST_ENGINE.md tests/ghost-engine-run.ts tests/ghost-engine-profile.test.ts tests/ghost-engine-doors.test.ts tests/ghost-engine-order.test.ts tests/ghost-engine-http.test.ts tests/ghost-engine-web.test.ts tests/ghost-engine-instructions.test.ts tests/ghost-engine-ledger.test.ts tests/ghost-engine-service.test.ts shared/src/ghost-engine/mint.ts shared/src/ghost-engine/site.ts shared/src/ghost-engine/flows.ts web/src/ghost-engine-wallet.ts tests/ghost-engine-pool.ts tests/ghost-engine-stand.ts tests/ghost-engine-mint.test.ts tests/ghost-engine-flows.test.ts tests/ghost-engine-launch.test.ts server/src/index.ts web/vite.config.ts; do cmp -s "$C/try/$name" "$C/repo/$name" || stop "the patch does not give $name as it was tested"; done
find "$C/try" "$C/before" -maxdepth 0 -exec rm -rf {} +
AFTER=$(fingerprint)
[[ "$BEFORE" == "$AFTER" ]] || stop 'the repository changed while the gate ran'
find "$C/repo/node_modules" -maxdepth 0 -exec rm -rf {} +
printf '%s\n' "$W" "$S" "$R" > "$C/evidence/paths.txt"
(cd "$C" && find . -type f ! -path './evidence/v56b-results.sha256' -print0 | sort -z | xargs -0 sha256sum) > "$C/evidence/v56b-results.sha256"
say "the patch holds 32 files and applies to a fresh copy of the repository; the repository itself was not touched; node_modules was removed from the candidate"
printf 'GHOST V56B THE FLOWS OF THE PAGE PASSED -- ON A LOCAL VALIDATOR WITH TEST KEYS. NOTHING WAS DEPLOYED.\n'
printf 'Read %s/FLOWS.md: section 2 says what was added, section 3 what the run shows, section 4 what it does not show, section 5 what is not built, section 6 what is yours to decide.\n' "$C"
printf 'The patch is %s/ghost-engine-v56b.patch. To put it into your repository, when you have read it:  cd %s && patch -p1 < %s/ghost-engine-v56b.patch\n' "$C" "$R" "$C"
printf 'The independent audit, the ceremony and a rehearsal on a real network remain OPEN. Never deploy.\n'
