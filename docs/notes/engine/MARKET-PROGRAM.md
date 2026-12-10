# V49B: the program that is the ring

TEST ONLY. Synthetic keys and tokens, two seeded verifying keys, an in-process harness. No ledger, no signatures.
Read sections 5, 8 and 9 before quoting this.

This file describes a run that ended with the PASSED line and `evidence/v49b-results.sha256`. The gate writes it
before anything is built: in a candidate of a stopped run it describes what was intended, not what happened.

## 1. What ran

V49A proved two relations and no program. This gate is the program: revision 5 of the GHOST program
(`program/src/lib.rs`), built with the two verifying keys V49A exported, run under Mollusk against the released
shielded pool program. The two relations are unchanged, byte for byte, and so are both keys.

- **The program registers as a ring.** The pool lets a ring authorize every move of the notes that carry its id.
  From here on, a note of GHOST moves only in a pool transaction this program has signed.
- **Three markets on one shielded tree**, one per fee tier, created and opened by their creator, interleaved as
  on a ledger. The numbers are the ones V49A proved, number for number.
- **Twelve orders.** Eight from shielded notes: one small proof, a relayer submits it, nothing in it names its
  maker or the market. Four by a public deposit: no proof at all.
- **Sixteen transitions through the market door and two refunds through the refund door.** Each is one
  application proof (the circuit tool, seeded key) and one pool proof (your prover, made during the run).
- **The service starts from the ledger.** Before every transition it reopens the market from its account and the
  pool key, and it finds every order by scanning with one viewing key. It holds no signing key of any market:
  there is none.
- **Everybody who is paid finds the note alone**: 15 payments opened from what a door published, with the
  secret of the one who was paid, and with no other.
- **172 wrong instructions refused**, each by its error code (section 4).
- **A separate checker** (`check.py`) reads the ledger byte by byte and shares no code with the run (section 7).

## 2. The program

A market is the account at the program address made from the token's mint. That address owns the market's two
reserve notes and every order made out to it. It has no key: its nullifier secret is the public constant zero,
so the only thing that protects its notes is that the pool asks for its signature, and only this program can
give that signature.

**What it lends the ring's signature to.**

| Door | Who may use it | What the program asks |
|---|---|---|
| deposit | anybody | nothing more than the pool does |
| transact | any owner of notes | a rail on which owners authorize their own notes |
| market door | whoever delivers a proof | a proof of the market relation for exactly this transaction and state |
| refund door | whoever delivers a proof | a proof of the refund relation for exactly this transaction |

A market's address signs only behind the last two. There is no operator key, administrator, pause, upgrade
hook, fee switch or fallback path.

**The statement is not taken from whoever delivers it.** This is the difference to V47B. The program writes the
33 fields of a market statement itself:

- from the market's account: the config (market address, mint, ring, fee tier, the creator's and the platform's
  address), the version, the phase, the state hash, the two reserve notes and the key commitment;
- from the pool transaction it is about to sign: the two new reserve notes and the private transaction hash;
- from the instruction: only what is new - the successor state hash, the phase after, the slot window, the
  next key commitment, the encrypted checkpoint and the encrypted result.

Then it verifies the proof against that statement. A proof for another market, another state, another pool
transaction or another window is a proof of another statement, and fails. Nothing has to be compared by hand,
so nothing can be forgotten. After the pool returns, the account holds the successor.

**Beside the proof, the program holds four rules of its own:**

1. The opening (version 0) is taken only from the creator's own wallet. Your decision: the creator alone opens.
2. The clock slot is inside the statement's window, and the window is at most 32 slots.
3. What a market's address signs is on the rail where owners sign, moves nothing public in or out, and carries
   nothing beside its notes.
4. A refund may land from its first slot on; the proof holds the order's last slot below that slot.

**The refund door reads no market and writes none.** It is given a mint, derives the market's address from it,
and signs for that address. A refund does not depend on the market's state, on the pool key or on whoever runs
the market: its maker builds it, and a relayer can deliver it. In this run the first refund also settles on a
copy of the ledger from which the market's account is gone.

**Creating a market.** The mint must be the launch profile's: the classic token program, six decimals, exactly
1,000,000,000 tokens minted, nobody able to freeze. The signer must hold the mint authority, and the program
gives it up in the same instruction: nobody can register a market for somebody else's token, and nobody can
ever mint again. The creator names the fee tier (2%, 3% or 4%), the shielded address her 30% is paid to, the
name (1 to 32 bytes), the symbol (1 to 10 capital letters or digits) and a metadata link (up to 200 bytes). She
also names the state she will open the market from and the two notes she deposits for the market's address:
the whole supply and one lamport. The relation opens a market with exactly those, so none of the supply is
hers. The platform's address is a constant of the build, the same for every market.

**Staging.** A door's payload is the proof (256 bytes) and the pool transaction (up to 1,152 bytes here). It
does not fit one transaction, so it is staged in an account named by its owner and the SHA-256 digest of the
payload. A stage is opened with its first 900 bytes, takes the rest in order, expires within 32 slots and
returns its rent when the door has passed or its owner cancels it. Lamports somebody sent to a stage's address
beforehand do not keep it from opening: its owner pays what is missing and has all of it back at the end.

## 3. A market's life, as the run shows it

1. **Create** (the creator). The market account exists; version 0; the mint authority is gone.
2. **Deposit** (the creator). The whole supply and one lamport become two notes of the market's address.
3. **Open** (the creator, from her own wallet). The two notes become the two reserve notes. She chooses the
   first pool key.
4. **The first move** (the service). It needs the first pool key, which the creator hands over, and it may
   choose the next key freely. From then on the key the creator knows opens nothing: checked for all three
   markets. If a creator keeps her key, she runs her own market. She cannot take anything from it (section 5).
5. **An order.** From shielded notes: one transaction of the maker's own, through the transact door. By public
   deposit: one deposit. Either way the order is a note of the market that commits to the side, the price
   limit, the last slot and the address to pay.
6. **A fill** (the service, through the market door). The order and the two reserve notes in; the two new
   reserve notes and the payment out. The relation holds it to the pool's price, the order's limit and its last
   slot, and to the address the order names.
7. **A claim** (the service, through the market door). The fees owed to the creator or to the platform, as a
   note to the address the market was created with.
8. **A refund** (the maker, through the refund door, any time after the order's last slot).

In this run: a fill lands in the last slot of its window and of its order, and is refused one slot later; an
opening lands in the first slot of its window; a fill is refused one slot before its window; both refunds land
in the first slot they may and are refused one slot earlier; the buy that completes the curve graduates the
market and returns three SOL; two markets are bought to half their supply and sold back to nothing; a stage is
written and acted on in its last slot, and refused one slot later.

## 4. What is refused

172 instructions, each by its code. `snapshots/refusals.tsv` names every one.

| What | Count | By |
|---|---|---|
| a proof that is not for this market, state, pool transaction, window or door | 32 | the program (7435, 7443) |
| what a market's address must not sign: a public transfer, a message, another rail | 13 | the program (7436, 7444) |
| a slot outside the window, or before a refund's first slot | 7 | the program (7434, 7442) |
| an opening not delivered by its creator | 2 | the program (7433) |
| a wrong account, signer, length or market at a door | 16 | the program (7430 to 7432, 7440, 7441) |
| a stage or an allocation: not its owner's, out of order, too long, late | 34 | the program (7420 to 7427) |
| a creation: fee, name, symbol, mint, authority, address, no field element | 29 | the program (7410 to 7416) |
| the entry, the plain doors, and an address of the program that arrives signed | 25 | the program (7400 to 7404) |
| the pool's own proof does not hold for the bytes delivered | 8 | the pool (7008) |
| the pool asks for a signature the plain door does not give | 3 | the pool (7009) |
| a note that is already spent | 3 | the pool (7043) |

Four kinds are worth reading twice:

- **Delivered twice.** A transition that has settled is delivered again with the same proof: the state moved on,
  so the statement the program writes is another one (4 cases).
- **The pool refuses what the program accepts.** A reserve note's encrypted body, or the note a fill pays, is
  not in the statement, so the application proof still verifies; the pool's proof does not, and nothing settles.
- **A refund of an order that was filled.** The refund relation accepts it, because the order's last slot has
  passed. The pool refuses it, because the fill spent the note. One valid proof in this run never settles.
- **An account that only looks like a market.** A copy of a market's bytes under another program, a stage made
  exactly as long as a market, and an address where nothing was created are each refused (7432). The program
  signs for a market only from an account it made itself.

## 5. Who can read what, and who is named

**The public** sees, for every transition: which market moved, its version, the slot window, the phase before
and after, how many notes went in and out, and ciphertext. From the number of notes it can tell an opening, a
claim, a fill and the buy that graduates a market apart; it cannot tell a buy from a sale. It sees no reserve,
price, fee or amount: the checker searches everything the run published for 78 hidden numbers and 86 blindings
and keys, and finds none.

**An order from shielded notes names nobody.** In this run the hidden trader is named by 0 of the 73
instructions, by any of her keys. Her order does not name the market either: the service finds it by trying
its viewing key on every output.

**An order by public deposit is public** in its maker and its amount, as any deposit is. It does not name the
market. A fill that follows a few slots later can be guessed to be its fill.

**The service** (whoever holds a market's pool key and the viewing key its notes are encrypted to) reads
everything of that market: both reserves, both fee ledgers, every order's terms and the address it pays. It
decides which order is filled next. It cannot fill an order beyond its limit or after its last slot, pay
anybody but the address an order names, pay fees to anybody but the two addresses of the market, take
liquidity out, or stop a refund. Those are the relations' rules, and the program holds every proof to the
stored state. It can stop: then orders are refunded after their last slot, and fees wait.

**A trader** opens what she was paid from the door's instruction alone, with the blinding of her own order
note. She does not need the service for that, and nobody else can do it without that blinding.

**The creator and the platform**: their shielded owner hashes are in every market account. A claim is found
with the viewing key of the one it pays.

## 6. What it costs

Sizes are for a transaction of the common format with a compute unit limit and a price per unit; the limit is
1,232 bytes. They are computed by the checker; a signed ledger will show them.

| What | Transactions | Largest | Who pays |
|---|---|---|---|
| an order from shielded notes | 1 | 1,224 bytes | a relayer |
| an order by public deposit | 1 | 705 bytes | its maker |
| a transition (opening, fill or claim) | 3: stage, write, door | 1,232 / 799 / 988 bytes | whoever delivers |
| a refund | 2: stage, door | 1,107 / 559 bytes | a relayer |
| creating a market | 1 | 547 bytes | the creator |

- **Rent.** A market account is 1,008 bytes: 7,906,560 lamports, paid once by the creator. A stage holds between
  6,869,520 and 11,275,200 lamports for a few slots and returns them.
- **The pool's fee** is 5,000 lamports for each ring transaction, as the pool's default tree fees have it.
- **No fee of the program.** The program charges nothing for an order, a fill, a refund or a stage. The trading
  fee is the relation's: 2%, 3% or 4% of the quote side, 30% to the creator and 70% to the platform.
- **Compute units** are in `evidence/gate-status.json` and `snapshots/measures.tsv` for this run. A door
  verifies its own proof and then calls the pool, which verifies its own. Every instruction of the run stayed
  within the 1,400,000 units a transaction may ask for, or the run would have stopped.

A stage that opens with a full chunk fills its transaction to the last byte. A client that wants room, or pays
no price per unit, sends a smaller first chunk.

## 7. The separate check

`check.py` computes the three markets again from the twelve orders in plain integers and holds them against
the numbers V49A proved. Then it reads the 73 instructions from their bytes. For each of the 18 statements it
writes the fields as the program must - from the market account before, the staged pool transaction and the
instruction - and holds them against the statement the circuit tool proved. It decrypts all 16 checkpoints with
the pool keys and accepts each only because it recomputes the state hash and both reserve notes. It opens all
15 payments. It rebuilds every market account byte for byte, the Merkle root after each of the 34 operations,
every stage address and all 52 nullifier records, and follows every lamport and token: at the end, custody
holds exactly what the 18 unspent notes say, and each supply is whole.

It verifies no proof and does not open the notes' encrypted bodies: the circuit tool, the two programs and the
SDK did, and their results are what it recomputes.

## 8. What this run does not show

- **No ledger.** Mollusk takes signer flags at face value, charges no transaction fee, has no transaction size
  limit and no blocks, and hands back the prior accounts when an instruction fails. That a program address
  cannot sign a transaction is the runtime's rule; here it is the program's own check that refuses a market
  flagged as a signer. Signatures, sizes, rollback and timing are for the signed ledger run.
- **No service.** The test plays it: it holds the pool keys and the viewing key in memory. A real one must keep
  them, back them up, quote prices, and choose what to fill.
- **No price is published.** The program publishes ciphertext. A trader learns a price from the service and is
  protected by her own limit, not by seeing the reserves.
- **No withdrawal.** Nobody takes a note out of the pool in this run. V48A measured the rails; a trader's
  withdrawal is her own transaction through the transact door.
- **The pool's side of a launch.** The pool's governance activated the ring, and the test put the pool's vault
  for each token in place. On mainnet both are the pool's decisions (section 9).
- **Seeded keys.** Anyone can forge a proof under either verifying key. The program refuses to run with keys of
  another kind, so this build cannot be mistaken for a release.
- **Rules nothing here can reach.** Some checks of the program repeat what another program guarantees or what
  its own addresses imply: that the mint authority is gone after the token program was asked to remove it
  (7415), that the pool changed no market account (7438), that a stage's header names the owner and the digest
  its address was derived from, that no program account is executable. They stay in the program; no
  instruction of this run fails because of them.
- **No review.** Nobody independent has read the relations or the program.

## 9. What is yours to decide, and what a launch needs from outside

**Decided and built in:** the creator alone opens; anybody trades without holding a key; the creator's 30%
continues after graduation; $PRV stays listed as it is (nothing here touches it); no charge for an order.

**Still yours:**

1. **Who runs the service, and who keeps the pool keys and the viewing key.** One secret per market after the
   first move. If it is lost, that market stops for good: orders are refunded, the reserves stay where they are.
   How it is backed up is part of this decision.
2. **Whether the creator must hand over.** As built, a creator who keeps her first key runs her own market.
   The launchpad's client can make the handover part of opening, so that no creator ever holds a key alone.
3. **Cancelling an order before its last slot.** Not possible as built: a maker chooses a short last slot.
4. **The order of fills.** The service decides it, inside each order's limit. Not constrained as built.
5. **"Taxes".** Read as the three fee tiers. Tell me if you meant something else.

**From Helius, before a launch on their pool:** that the GHOST ring is activated; whether anybody may create
the pool's vault for a new token, or who does it for every launch; and that the ring's settings stay as
registered here (no ring authority, so nobody can pause it).

## 10. What is built next

The service as a program of its own (keys, scanning, quoting, proving, delivering), and the signed ledger run
in which this program, the service and your prover meet under real transaction limits. After that the
launchpad's pages are moved onto it. The independent audit and the ceremony remain open, and neither can be
replaced by a local run.
