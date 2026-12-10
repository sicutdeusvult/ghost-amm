# The GHOST engine in this repository

**Stage: tested on a local validator. Not audited. Nobody but its writer has read it.**

This document says what the code under `shared/src/ghost-engine/`, `server/src/ghost-engine*.ts` and
`web/src/ghost-engine*.ts` is, what it has been held against, and what is not there yet. It makes no claim that
anything here is ready for mainnet. The existing rails of this site are not touched by it. Whether a program
of the engine is on a ledger, and whether its ring is active there, is not for a document to say: this site
reads it from the ledger, and every page of the engine says it ("Where the engine stands", below).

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
| `shared/src/ghost-engine/ring.ts` | The ring of a GHOST program: the three constants a program is built with, the one instruction with which it registers its ring, a wallet sending it, and what a ledger says of a program and its ring: who may replace the program, whether it is a given file, of which kind a file is, and how the network's switch for the newest kind stands. |
| `ops/ghost-engine.ts` | The operator's commands for a program of your own: `engine:constants`, `engine:ring`, `engine:register`. See "A program of your own". |
| `shared/src/ghost-engine/markets.ts` | The markets of a GHOST program as the ledger shows them to anybody: the account of a market read by the offsets the program writes it at, the question a node is asked for all of them, the list this site hands out, and what a page does with text a creator typed. See "The list of markets". |
| `shared/src/ghost-engine/fate.ts` | What became of an order: the tags the service publishes an order's payment under, made again from what the order's maker kept, and the transaction of the market that carries them: a fill, or a refund. |
| `shared/src/ghost-engine/spend.ts` | What a wallet makes of a note it holds. An order, which is how it sells: the notes the order makes, what is published of them, the statement the pool's SDK assembles, and the engine's instruction that carries it. And lamports that leave the pool: the same with an amount and an address in the open, and the rest a note again. It takes from outside where the note is in the pool's tree, the proof, and the owner's signature over the transaction's digest. |
| `server/src/ghost-engine.ts` | What this site passes on to the public: `/api/ghost-engine/market/:mint`, `/views` (the same of up to 24 markets in one answer), `/quote/:mint`, `/opening/:mint`, `/register`, `/claim`, `/profile`, and `/config`, which says which program and which two shielded addresses the engine is. Never the service's status, never a turn. |
| `server/src/ghost-engine-markets.ts` | `/api/ghost-engine/markets`: the newest markets of the engine's program, read from this site's own node. It asks the service nothing and works without it. |
| `web/src/ghost-engine-wallet.ts` | The wallet that is unlocked in a tab and the ledger behind this site's relay, as the flows take them. One code path for this site's own wallet and for a wallet extension. |
| `web/ghost-engine.html`, `web/src/pages/ghost-engine.ts` | The page: a market as the engine shows it, an estimate, and three things that sign: a launch, a purchase, and a creator asking for her fees. One thing reads and sends nothing: what the market shown has paid the wallet. It keeps the orders a wallet made in the browser's own storage. |
| `web/src/ghost-engine-markets.ts`, `web/src/pages/ghost-engine-markets.ts` | The list on the page: one row for a market, built of text, with a button that shows the market. |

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

A market completes its curve on a ledger of its own (`tests/ghost-engine-curve.test.ts`), started like the third.
A first purchase of 2 SOL leaves the market on its curve, and this site says how far: the lamports the curve has
collected, of the 88,576,623,265 that complete it. A second purchase holds 120 SOL, more than the curve still
takes. This site's estimate says so before the order is made: that it completes the curve, and how much of it
comes back. The service uses what completes the curve, to the lamport, and pays the rest back in the same
transaction: the buyer finds two notes, what she bought and her change, and both tags of her order stand on
the ledger, side by side. From then on the market is a pool: a purchase and a sale are filled in it, and the
creator is paid her share of the fees of all four fills. Right after its curve is complete a market is valued
one lamport under 420 SOL, because a valuation is a whole number of lamports; rounded down to three digits, this
site shows 419 SOL.

And the keys (`tests/ghost-engine-keys.test.ts`), on a ledger whose engine holds other keys than the service
proves with. The token and the market of a launch land there, for they carry no proof. The opening carries a
proof of the market's first state: the node tries it before it sends it on, and the program fails it with its
error 7435. Nothing is sent, and the market stays closed. The gate that delivered this code ran that test with a
program that holds the keys of a setup made in parts, and a service that proves under the seeded test keys.

The ring (`tests/ghost-engine-ring.test.ts`), on paper: the registration this repository builds for the run's
program is the instruction the run sent, and the activation the pool's SDK builds is the run's too; for a program
of another address both differ in the program and in the address of its ring, and in nothing else. The three
constants this repository computes for the run's program are the ones in the source that program was built from.
And what a ledger keeps of a deployed program is read from bytes made here: who may replace it, whether it is a
given file, and that one changed byte makes it another.

And a deployment, rehearsed (`tests/ghost-engine-deploy.test.ts`), on a ledger that holds a GHOST program at an
address of its own, with the same file deployed once more through the loader, by the Solana tools, at an address
it was not built for. The test reads what the loader left: the file, byte for byte, of the newest kind, which
the wallet that deployed it may replace. At that address the program refuses to register a ring, with its error
7400. At its own address it registers its ring, sent by a wallet that has nothing to do with it; the ring waits,
and the pool refuses a deposit into it with its error 7059; whoever governs the pool of that ledger, a test
wallet, activates it, and the same deposit goes through. The gate that delivered this code ran the four tests
with the service, too, on such a program: one built for an address and a platform of its owner's, in the newest
format.

The list of markets (`tests/ghost-engine-markets.test.ts`), on paper: an account written here as the program
writes one is read, and every change to it is refused with its reason; a node's answer is read newest first,
wherever the node put a market, as many whole as was asked and the older ones counted, and what is no market
in it is set aside; the route hands out what the accounts say, keeps it, asks its node
once for everybody who asks at one moment, and says nothing of what its node said when it failed; a creator's
text is shown as text, and a link that is no plain https address is not offered. With a run of the engine, the
accounts are the run's own: every account of a market the run's ledger kept, after its creation and after each
change, is read, and says what the run had done to that market by then. And on three ledgers, by the tests
with the service: a market that was created and not opened, two markets on their curves, and a market that is
a pool are listed by this site as what they are, each row held against the account itself.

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

And the page itself, in a browser (`tests/ghost-engine-page.test.ts`), on a ledger of its own with the service.
Chrome or Chromium is started without a window and driven over its own debugging protocol
(`tests/ghost-engine-browser.ts`: a child process and a WebSocket, no package added). It opens the pages as
`npm run build:web` made them. Behind them stands this site's own relay to the ledger (`server/src/proxy.ts`),
with the local validator as its node, and this site's routes to the engine. Every answer carries the headers
this site's server puts on every answer (`securityHeaders` in `server/src/http.ts`), its content security policy
among them: the browser holds the pages to that policy as it does on the site. A wallet of this site's own kind
is made by the wallet page's own form, in the tab; a test wallet of the run sends it lamports. Then the engine's
page is pressed as a visitor would press it: a launch (three transactions the wallet of the tab signs), the list
read again, the market shown from its row at 30 SOL, an estimate, an order (one transaction), the service's
fill, and what the market paid, read from the ledger. At the end the page has asked nobody but this site, the
browser's policy and the relay have refused it nothing, no error went uncaught, and its code wrote no error to
the console. Other answers that were no success are said and do not fail the test. Where this was written they
were what a local stand does not have: the pool's indexer, which the wallet page asks for a wallet's notes, and
two routes of the site that are not the engine's.

Every press is the browser's own pointer, moved to the middle of the thing that is pressed, and only where the
browser says that this thing is the topmost there (`tests/ghost-engine-browser.ts`): what a notice, a menu or
another part of the page lies over cannot be pressed, as a visitor could not press it. Where the site opens a
notice over its pages on a first visit, the test finds that nothing under it can be pressed, turns the wheel
until the end of its text is on screen, ticks its box and accepts it, and only then touches the page. A field is
pressed into with the pointer and its value then set by script; an option of a list is chosen by script once
the pointer has found the list; no key is typed. The test reads the words of the page, not how they are drawn.
Where it is told a file, it has the browser take one picture of the engine's page, from its top to its end,
when the page has found what the market paid. Nothing looks at that picture: it is there for somebody to look
at. No wallet extension has signed anything of this yet, and no other browser has opened the page.

The run was made with the pool's Rust SDK, version 0.10.0. What is built here is built with the JavaScript SDK
this repository pins, `@heliuslabs/spr` 0.9.0-alpha. That the two agree on every one of those bytes is what
these tests show. Eight things come from the SDK's `internal` module, which may change without notice: the codec
of a deposit into a ring, the hash of bytes as the pool's circuits take it, the nullifier key that is nobody's,
for the accounts of a deposit into a ring `depositAccounts`, `depositLayout` and `ringAuthAddress`, and for a
transaction a wallet makes of its own note `assemble` and `authorizeHiddenOwner`. The SDK is pinned to one exact
version, and the tests fail if any of the eight moves. To have a proof made, the tests take two things more
from the SDK: the client of the pool's prover (`ProverClient`, from `internal`) and the key holder that puts
the wallet's nullifier secret into what is asked (`LocalKeys`, from `wallet`).

## The list of markets

A market has an account of its own, at an address the program derives from the market's mint. The program
writes it when the market is created, 1008 bytes that begin `GHOSTMK5`, and it holds in the open: the mint, the
wallet that created the market, the fee, the name, the symbol and the link the creator typed, the slots the
market was created, opened and completed its curve in, and whether it is on its curve or a pool. What the market
holds and what it is worth is not in the open: that part of the account is encrypted to the service.

So the markets of a program can be listed from the ledger, by anybody, without the service. `markets.ts` reads
one such account (`readMarketAccount`) and refuses bytes that are not written as the program writes them, or
that are not at the address the program derives for the mint they name. `marketsQuestion` is what a node is
asked: the accounts of the program that are as long as a market's and begin as one begins. This site asks its
own node (`server/src/ghost-engine-markets.ts`), keeps the answer for ten seconds, and hands out the newest two
hundred markets with the number of all of them, at `/api/ghost-engine/markets`. A visitor names nothing: no
address, no method and no node of theirs is passed on.

A node answers that question with every market's whole account, in an order of its own. Which markets are the
newest is settled first, for all of them, from the slot each account says it was created in (`readMarkets`).
The newest two hundred are then read whole, each held to the address the program derives for its mint; the
older ones are counted, and of those only this much is looked at: that each is an account of the program, as
long as a market's, and begins as one begins. This site reads no answer of a node beyond 8 MiB, which is some
five thousand markets. Beyond that the route says that the list could not be read.

Four things a list is not.

- **It says nothing of what a market is worth.** That is another question, to the service, answered in steps
  and rounded (`/api/ghost-engine/market/:mint`). The page asks it for one market, when "Show" is pressed.
- **It leaves out what moves with every fill.** A market's account also says how often its state changed and
  in which slot it last did. Anybody can read both from the ledger. This site's list does not carry them: a
  view in steps is there so that this site does not tell the public every fill as it happens.
- **A name is what somebody typed.** Anybody can create a market under any name, any symbol and any link. Two
  markets can carry one name, and a name can be made to look like another: a token is its address. The page
  puts every such text in as text, never as markup; it shows a mark in the place of a character that is not
  seen (`shownText`); and it offers a link to follow only where the link is a plain https address, shown as
  a browser reads it (`linkToFollow`). This site has looked at no link.
- **A node is believed for what it hands out.** It can leave a market out, or hand out an old state. It cannot
  make this code take an account for a market that is not written as one, at the address of its mint.

## The engine as this site's one way to launch

One setting on the server, `GHOST_ENGINE_ONLY=YES`, makes the GHOST engine the one way to launch a token here.
It is off unless it is set, and `NO` is off. What it does is in `server/src/ghost-engine-only.ts`.

- **The pages.** The front page is the engine's markets (`web/ghost-home.html`), and `/create` is the engine's
  launch form (`web/ghost-launch.html`). The form that launched on a Meteora curve is no longer served, and
  neither are the form that launched a native market and the list of the native markets (`/native-launch`,
  `/native-markets`): the two lead to the front page. A native market's own page, the page of its fees and the
  page of the native program's state (`/native-token`, `/native-fees`, `/ghost-markets`) are served as they
  were. A market of the engine has a page: the engine's page shows the market
  its address names (`/ghost-engine?mint=`), and the front page's rows and the launch form lead there. Without
  the setting the two new pages are pages of the build at their own addresses, `/ghost-home` and
  `/ghost-launch`, and the first says that it is a preview.
- **The API.** The two requests the Meteora launch form made of this server (an image, a token's metadata) are
  answered with 410. What the pages of the native markets read (`/api/ghost-markets`, which only reads) is let
  through. `/api/ghost-engine/launches` says which of the two this site is and which earlier tokens it still
  shows, with the setting or without.
- **The tokens launched here before.** Only the kept ones are shown: the platform's token, unless
  `GHOST_ENGINE_KEPT_TOKENS` names others (token addresses separated by commas, at most twenty). Everything
  that lists tokens lists the kept ones and no other (`shownStore`): a page of the market, the tokens among
  some mints, by which a wallet names what it holds, the tokens of a creator, the totals, and the names the
  Rings page gives to mints. A token that is not kept has no answer of its own at `/api/tokens/<mint>`, and its
  page says that this site shows none for it. It does not say that the token was never launched.
- **The foot of every page.** A build made with the setting set (`GHOST_ENGINE_ONLY=YES npm run build:web`)
  has the engine's facts in the foot of every page and no link to the native markets. `engineFooter`
  (`web/src/ghost-engine-footer.ts`) makes that foot from the site's own, so the release stamp and the rest
  stay the site's, and the build fails if the site's foot is no longer written as it knows it. Where the server
  runs with the setting over a build made without it, it says so in its log, once, when it starts.

What it leaves alone, on purpose. Nothing is deleted: a token that is not shown is a row this server no longer
reads out to visitors. This server goes on doing for it what it did. Its prices are read, the files its metadata
points to are served, and the keeper of the fee modules claims and pays what its settings say. For a token with
fee modules only this server's wallets can claim the creator's fees (`server/src/modules.ts`), and the keeper
leaves alone a token the database does not hand it. So the setting takes a token from what visitors are shown,
and not from what the indexer and the keeper are handed (`token`, `allTokens`). Whether to stop any of that
upkeep is a decision of its own, and no setting here takes it.

What follows from showing less. Where this site asked whether a token was launched here, it now knows that of
the kept ones only. A token that is not kept is, to the swap page, a token from outside, traded through Jupiter
where that is switched on; the wallet page shows it by its address and offers no burn for it; and the rule that
keeps a creator from paying out a token of their own to a list no longer knows it as theirs.

What it does not do. It closes no pool: a token launched on a Meteora curve trades on Meteora as before, and a
creator who holds the creator role themselves claims there what is theirs. This site no longer shows the way.
It does not close a native market's own page or the page of its fees. Those pages are how this site lets a
holder sell a token of a native market and a creator claim its fees, and a Meteora pool has other doors where a
native market may have none: closing them could leave somebody with no way to what is theirs. The foot of a
build for the engine alone no longer leads to them; the wallet page still does.
It does not make the engine live: a launch form is closed until the engine's ring is active on the ledger and
the engine's service is connected (`GHOST_ENGINE_URL`), and says why it is closed (the next section). And the
docs pages of this site (`web/src/docs`) still describe the launch on a Meteora curve: the setting does not
change them.

`tests/ghost-engine-only.test.ts` holds this on paper: the two settings as they are read; what the site shows
of the database, against a second database that has the kept tokens and no other, for every order, search and
page of the list and for the totals; what stands in front of the API and of the pages, asked over HTTP; the
foot as it is made; and what the two pages ask and take. `tests/ghost-engine-only-page.test.ts` presses it in a
browser on a ledger: the front page, the launch form at `/create`, a launch, the market it opened, a purchase,
the list, the two closed pages, and the pages of the native markets that are left. One thing there is the
test's own: what the site's list says of the kept token.
That list is this server's database of tokens launched on Meteora curves, and no local ledger has one.

## Where the engine stands, and a launch form that waits

Three things have to be so before a token can be launched on the engine, and each is in the open on the ledger:
the engine's program is at its address; the program has registered its ring with the shielded pool; and whoever
governs the pool has activated the ring. Until the third, the pool refuses everything in the ring.

`GET /api/ghost-engine/standing` (`server/src/ghost-engine-standing.ts`) reads the three from this site's own
node and hands out where they stand: `program` is `absent` or `deployed`; for a deployed program, `replaceable`
says whether somebody may still replace it and `slot` the slot it was deployed in or last replaced; `ring` is
`absent`, `waiting`, `paused` or `active`. It reads three accounts: the ring's registration, which it takes
for one only in an account of the pool's, since anybody can send lamports to that address; the account at the
program's address; and the first 45 bytes of the account that keeps the program's file, not the file. It does
not ask the service. An answer is kept for fifteen seconds, one question waits for another, and one visitor may
ask thirty times a minute. Without a node or without `GHOST_ENGINE_PROGRAM` it answers that the engine is not
connected.

Every page of the engine carries one sentence about this (`web/partials/enginestage.html`). As a page is built
the sentence says the one thing that needs no question: that the engine has not been audited. The page then
writes it again from the route's answer (`web/src/ghost-engine-standing.ts` has the words,
`web/src/ghost-engine-stage.ts` puts them into the page): that this site is not connected to the engine; that
where it stands could not be read; that its program is not on the ledger; that its ring is not registered,
waits to be activated, is paused, or is active. Every one of them says that the engine has not been audited,
and for a deployed program who may replace it: nobody, or whoever holds that right, who can replace it with any
other program and with that take what its markets hold.

A launch form is closed until a launch can be sent: the ring is active, and this site says where the engine's
service is (`/api/ghost-engine/config`). Its button is off, the line beside it says why, and a form that is
submitted some other way sends nothing. While it is closed the page asks again every twenty seconds, as long
as somebody is looking at it, and the form opens by itself. So a site can be set up before the ring is
activated: it says that the ring waits, and on a page somebody is looking at the form opens within a minute of
the activation, with nothing to do on the server. Once the form is open the page stops asking: what a launch
runs into after that, the launch says itself.

What the sentence cannot say, because no ledger says it: whether the program at the address is the file a
gate built (`engine:ring <program> <file>` compares the two), how the keys its proofs are checked against
were made, and who runs the service. The launch form and the engine's page say of the keys what holds for the
keys this code was delivered with: that one person made them alone, and is trusted to have kept nothing of
what the making left over, because with it a false proof can be made. That sentence stands in
`web/ghost-launch.html` and `web/ghost-engine.html`, and is to be changed when keys of a setup of more parts
are in the program.

`tests/ghost-engine-standing.test.ts` holds the route and the words on paper, against accounts written as the
pool and the loader write them. `tests/ghost-engine-only-page.test.ts` holds the form in a browser on a ledger
whose ring is registered and left waiting: the form is closed and sends nothing, the ring is activated with the
pool's own instruction, and the form opens by itself.

## A program of your own

The run these tests are held against has a test program: at an address of 32 equal bytes, whose key nobody holds,
and built for a platform whose key anybody can derive. A GHOST program that is to be deployed is built for one
address and one platform, and three things stand in it as constants: its own address, under which alone it answers;
the element of its ring, which is the hash of that address and stands in every note of the ring; and the owner hash
of the platform's shielded address, to which 70% of every fee is owed. `programConstants` in `ring.ts` computes the
three, and `npm run engine:constants <program> <platform>` prints them. The platform is named by its shielded
address, 198 hex digits: for a wallet whose key is a file, it is the address this site's own wallet has for that
key. Whoever holds that key holds the platform's fees, and nobody else does.

A program file is of a kind: the version of the instruction set it was built for, 0 to 3. A network runs every
kind that was ever deployed on it. A network that has thrown a certain switch (SIMD-0500, the feature
`B8JJXCy5amZyWG9r7EnUYLwzXSXTxG7GZ1qZ1qggo83g`) lets only the newest kind be deployed, replaced, or made final.
The pool's published crate `spr-hasher` 0.8.0 does not build for the newest kind: its path for static syscalls
calls a function it does not define. The gate V64 adds that function to a copy of the crate, and builds the
program for the newest kind with it; built for kind 0, the copy gives the same file as the crate.

A deployed program is its ring. Three things follow. Whoever may replace the program can replace it with any
other, and so can take everything in the ring: `engine:ring` says who that is, or that nobody may. The ring comes
up in two steps, and the second is not the program's: the program registers itself, with one instruction anybody
may send (`engine:register`; the registration names no key, so nobody can pause the ring or hand it over), and
then Rings governance activates it. Until it does, the pool refuses everything in the ring. And Rings governance
can switch a ring off again.

```bash
npm run engine:constants <program> <platform>    # no network, no settings: one line, for a program to read
npm run engine:ring <program> [program file]     # mainnet, reads only
npm run engine:register <program>                # a dry run; with the word yes after it, DEPLOYER_KEY pays
```

The program itself is deployed with the Solana tools, by whoever holds the key of its address. Nothing in this
repository deploys anything, and none of the three commands was run against mainnet by the gate that delivered
them: what they do there is what the tests above do on a local ledger, with this repository's settings and its
own way of sending a transaction around it.

The order of things on a network, and who does each:

1. Whoever holds the key of the program's address deploys the file a gate built, and compares what the ledger
   holds with that file (`engine:ring <program> <file>`).
2. Anybody registers the ring (`engine:register <program>`, then with `yes`). From then on the pages of a site
   that is set up for the program say that its ring waits to be activated.
3. Rings governance activates the ring. Nothing here can do that, or hurry it.
4. This site is told the program (`GHOST_ENGINE_PROGRAM`), and with `GHOST_ENGINE_ONLY=YES` its front page and
   its launch form are the engine's. That can be done before the third step: the form is closed and says why.
5. The engine's service runs beside this server, and this site is told its door and the two shielded addresses
   (`GHOST_ENGINE_URL`, `GHOST_ENGINE_SERVICE_ADDRESS`, `GHOST_ENGINE_PLATFORM_ADDRESS`). Without it nothing can
   be launched, whatever the ledger says: the service proves the opening of every market.

When the third and the fifth are done, the launch form of every open page opens by itself.

## A launchpad's shape, figures in dollars, and this site's ring

The site is laid out as a launchpad, and scrolls as a page does. Its navigation is a bar across the top of every
page (`web/src/pad.css`, over Orbit): the mark and the links on the left, then the tint, what a SOL costs, the
network and the wallet. There is no rail at any width. Below 1180 points the links open from the bar's button, as
before, and up to a tablet's width the five places a visitor goes stand in the dock under the page. Nothing holds
a page still: the frame that once showed a page a screen at a time is gone, with every part of it.

The front page (`web/ghost-home.html`) says what to do first, with a small radar beside it that has a dot for
every token; shows the wallet in use, its SOL and how many tokens it holds, which is what everyone can see of it;
gives four figures (the tokens, how many are on a curve and in a pool, and what they are worth together); names
the newest launch; and lists every token as a card. The cards are the tokens still shown from before the engine
and the markets of the engine, in one list. They can be ordered (newest, by worth, by how near a curve is to
complete), picked (all, on a curve, in a pool), searched by a part of a name, a symbol or an address, and laid
out as rows; a dozen are shown, and a button shows a dozen more. A card is built of text, and all of it leads to
the market.

What a card says a market is worth, and how much of its curve is complete, the page asks of the service through
this site: `/api/ghost-engine/views?mints=`, one question for up to 24 markets, named by their mints in hex with
commas between (`server/src/ghost-engine.ts`). The page asks for the newest 48 open markets and no more, so a
front page of cards is two questions at most, and one visitor may ask 20 a minute, counted apart from what the
page of a market asks. The server asks the service about each market as the route for one market does, and
keeps what the service showed for half a minute: however many visitors open the front page, the service is
asked about a market once in that time. (The service reads the ledger before every answer, so a question to it
is a question to its node.) That a market is not shown is kept only two seconds, as everything else is, since a
market that opens is shown from then on. A market the service had no answer for is null in the answer; where it
has none for the first one named, the site says that the engine did not answer. The answer is the service's
view, in steps and rounded, so a card draws a curve as twenty steps and lights one for each twentieth that is
complete (`web/src/ghost-pad.ts`). Where the service does not answer, or a visitor asked too often, the page
stops asking until the list is read again, and a card shows where its market stands, which the ledger says, and
no figure. The engine publishes no
history of a price, no count of trades and no volume, so a card of its markets has no chart, no change over a day
and no volume: nothing is drawn that is not known. A token from before the engine keeps the figures this site
has of it.

The launch form (`web/ghost-launch.html`) is the same four fields in three groups, the fee as three keys, with a
summary beside it: the token as it will be listed, drawn again with every key from what the fields hold, as
text; the rules that are the same for every launch; the button; and the four steps of a launch, each marked as
it is done. The summary says the first and the last price of the curve in dollars, where this site has a price:
that is all the form reads the price for, and nothing it sends is made of it.

A market's own page (`web/ghost-engine.html`) shows the market and, beside it, what an order would get. What the
market paid a wallet, the orders made here and a creator's fees follow, and the list of every market comes after
them.

Volumes and market values are shown in dollars, on the front page and on the pages of analytics, of a
token, of the rings and of a market of the engine. The price is this site's own answer at `/api/usd`
(`server/src/usd.ts`): the server asks the node it already uses for wrapped SOL as a token with a price (Helius's
`getAsset` with `showFungible`), keeps the answer a minute, leaves a node that failed alone for a quarter of a
minute, and hands out nothing older than a quarter of an hour. Helius says of that price that it can be up to
ten minutes old. A figure in dollars is what the figure in SOL is worth at that price and no more: every page
says at what price, the figure in SOL is the title of the figure in dollars where there is room for neither, and
nothing a visitor types, pays or is paid is worked out from it. Where the server has no price, every page shows
SOL as before. `npm run usd:check` asks the node the same question once from the computer it is run on, and
prints the price or that there is none.

The page of the rings shows this site's ring and no other, where the site has one: the server says which program
is the engine's and where its registration sits (`/api/ghost-engine/ring`, from `GHOST_ENGINE_PROGRAM`), and the
page shows the mark, a drawing of notes going round it, what a ring is in three steps, the two addresses, what
the register says of the ring, and where the engine stands. The other rings of the network are counted in one
line. The explorer's two other views are a press away. A site that is told no program lists the register as
before.

## What is not here

- **A look at the pages in Safari on a phone.** The pages were looked at, and are tested, in Chrome, at the sizes
  of phones, a tablet and a desk. They are built from what Safari has had for years (grids, flex boxes, a link
  stretched over its card, `:has()` for the pressed key of a fee), and they scroll as any page does. Nobody has
  opened them on an iPhone yet.
- **What the engine does not publish.** A card of an engine market has no chart of a day, no change, no volume
  and no count of trades. The engine shows a market in steps, so that this site does not tell the public every
  fill as it happens; a chart of every change would undo that. A history of the steps themselves could be kept
  by this site's server and drawn. Nothing keeps one yet.
- **An order of every market by its worth.** The front page asks what the newest 48 open markets are worth, and
  orders those. With more markets than that, the older ones stand after them without a figure. A list of every
  market's view, kept by the server, would lift that. There is none yet.
- **A price that was read from mainnet by a test.** The route that hands out the price of SOL is tested against a
  node made up for the test, in the shape Helius's documents give. `npm run usd:check` asks the real node.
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
- **A list with prices, a list that is searched, a list of more than the newest two hundred.** The list says
  where a market stands and what its creator typed; a price for many markets at once would take a route of the
  service that answers for many, which is not built. Nothing sorts or filters the list, and nothing pages
  through it. Nothing holds a name against the names of other markets. And the list is read from one answer
  of a node that holds every market whole: for more than some five thousand markets it needs an index of its
  own, which is not built.
- **A service on a real network, and anything this repository did on one.** The program of the run the tests
  are held against stands at 32 bytes nobody holds a key for. The gate V64 builds the program for an address and
  a platform of its owner's and rehearses its deployment on a local validator; it deploys nothing, and no test
  here has sent anything to a real network. Whether a program of the engine stands on one, and whether its ring
  is active, a site reads from the ledger ("Where the engine stands"). The service has run beside a local
  validator only: its node client speaks plain HTTP, and it has not been run against a node of a real network,
  the pool's indexer there, or a prover that makes the pool's proofs for a ring of its own on one.
- **An independent review.** Nobody but their writer has read the relations, the program and the service. Until
  somebody else has, nothing here may hold real funds.
- **Keys that are settled.** The engine's two keys can be made in a setup of several parts, with the script
  `ghost-keys.sh` that the gate V63B carries; the mathematics is the circuit tool's. Until that gate every run
  used seeded test keys, which anybody can forge under, and the run these tests are held against still does.
  Keys of a setup are worth what its phase-1 file and the people who added a part to it are worth. And a key
  holds for its relation as it is: when a relation changes, its key has to be made again.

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

The test of a market that completes its curve needs a validator of its own, started like the third
(`GHOST_ENGINE_CURVE_LEDGER`), and a folder (`GHOST_ENGINE_CURVE_HOME`). The test of the keys needs one more
(`GHOST_ENGINE_KEYS_LEDGER`) and a folder (`GHOST_ENGINE_KEYS_HOME`); it is given two relations whose keys the
engine's program on that ledger does not hold (`GHOST_ENGINE_OTHER_RELATION`, `GHOST_ENGINE_OTHER_REFUND`).

Each of the tests with the service runs the engine as another program than the run's where
`GHOST_ENGINE_PROGRAM` names its address and `GHOST_ENGINE_PLATFORM` the shielded address of the platform it was
built for; the two are named together. The validator then has to hold that program at that address, and the
service has to be built for its ring. The test of a deployment (`GHOST_ENGINE_DEPLOY_LEDGER`) needs both, and the
address the same file was deployed at through the loader (`GHOST_ENGINE_DEPLOYED_AT`), the wallet that deployed
it (`GHOST_ENGINE_DEPLOYED_BY`) and the file (`GHOST_ENGINE_PROGRAM_FILE`).

Where `GHOST_ENGINE_LIST_RECORD` names a file, each of the tests with the service that lists the markets of
its ledger writes what this site handed out to it.

The test of the page needs a validator of its own, started like the third (`GHOST_ENGINE_PAGE_LEDGER`), a
folder (`GHOST_ENGINE_PAGE_HOME`), the site as `npm run build:web` made it (`GHOST_ENGINE_WEB`, the folder
`web/dist`), and a browser: Chrome or Chromium on the path, or the program `GHOST_ENGINE_BROWSER` names. Where
`GHOST_ENGINE_PAGE_RECORD` names a file, the transactions the wallet of the tab is named in are written to it,
and where `GHOST_ENGINE_PAGE_PICTURE` names one, the picture of the page. A
browser that root runs, or one this machine does not let make its sandbox (`GHOST_ENGINE_BROWSER_NO_SANDBOX=1`),
is started without its sandbox: the pages it opens are this repository's own, from this machine. The browser
keeps its profile and its files of the moment in one folder, made under the folder `TMPDIR` names (`/tmp` where
it names none) and removed when the browser is closed. That folder must not lie deep: a browser keeps a socket
in it, and the name of a socket cannot be long.

The test of this site with the engine alone needs a validator of its own, started like the third
(`GHOST_ENGINE_ONLY_LEDGER`), a folder (`GHOST_ENGINE_ONLY_HOME`), the site as
`GHOST_ENGINE_ONLY=YES npm run build:web` made it (`GHOST_ENGINE_ONLY_WEB`), and the browser. It registers the
ring of that ledger and leaves it waiting, and sends the activation itself while the launch form is on the
screen. Where
`GHOST_ENGINE_ONLY_RECORD` names a file, the transactions the wallet of the tab is named in are written to it,
and where `GHOST_ENGINE_ONLY_PICTURES` names a folder, three pictures of its pages are written into it.

The test of the site in a launchpad's shape (`tests/ghost-pad-page.test.ts`) needs no ledger: the site as
`GHOST_ENGINE_ONLY=YES npm run build:web` made it (`GHOST_PAD_WEB`) and the browser. It opens every page at the
sizes of two phones, a tablet and a desk, and fails where a page is wider than its window, where anything with
words in it stands outside the window to the left or the right, where a page is held still or cannot be scrolled
to its end, or where the navigation is not where that width has it. Then it presses the front page's keys, reads
its cards against the figures of its stand, takes the price and the service away, and types into the launch
form. Where `GHOST_PAD_PICTURES` names a folder, pictures of some windows are written into it. The browser is
Chrome: how Safari on a phone lays the same pages out, no test here says.

The gate that delivered this code builds and starts all of it and stops it again; its script shows the
commands.
