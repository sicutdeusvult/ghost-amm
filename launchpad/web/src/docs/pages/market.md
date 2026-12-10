The [Market](/) lists every token launched on this site, {{page_size}} to a page.

## The scope

At the head of the page is a round map of the tokens that lead the Trending order, the most traded of the last 24 hours: up to {{page_size}} of them. Each token is a dot, and everything about a dot is read from the same figures as the list under it.

| What you see | What it means |
| --- | --- |
| The ring a dot is on | How far along the token is. The outer ring holds tokens launched in the last 24 hours, the next one tokens on their curve, the next one curves that are more than 80% full, and the inner ring tokens that have graduated or are on their way to a pool. A curve that is nearly full is on that ring however new it is. |
| How large it is | Where the token stands in the Trending order. The most traded is the largest. |
| Whether it is filled | A filled dot rose over the last 24 hours, or since its launch if that is more recent, and a hollow one fell. A dim one did neither, or has nothing to compare with yet. |
| Where on its ring it stands | Nothing. A token's place round its ring comes from its address, so it is found again where it was. |

The panel beside the map shows one token: which ring it is on, in words, its market cap, its volume over 24 hours, its price and its progress. The small dial in the panel is its price drawn round a circle, from a day ago, or from its launch if that is more recent, clockwise to now. The farther from the centre, the higher the price.

Pass the pointer over a dot to see that token in the panel, and press the dot to open its page. On a touch screen the first touch shows it and the second opens it. The two arrows in the panel step through the same tokens, and work from the keyboard.

The map turns slowly and a line sweeps round it. A ring leaves each dot as the line crosses it. That is only movement: neither the line nor the rings mark a trade, and where a dot is on its turn says nothing about its token. All of it holds still under the pointer, and none of it moves if your device asks for less motion. The map covers tokens on Meteora curves and pools, like the totals under it.

## The four totals

Under the map are four figures. Three of them have an arc that shows a share.

- **Tokens launched**, and how many of them have graduated. The arc is that share.
- **Traded in 24 hours**, beside everything traded since each token's launch, on its curve and after it. The arc is the day's part of that.
- **Fees paid by traders** since launch. Every listed token's fee is one of three rates, so what was paid, over what was traded, lies between the lowest rate and the highest. The arc shows where.
- **Held in curves**: the reserves of every curve together. It is a share of nothing, so it has no arc.

The amounts are in SOL terms. With more than one [pair token](/docs/pairs) in use they are marked with `≈`, because tokens priced in another pair are counted at a fixed rate and not at a live price.

On a phone they follow one another down the page: the map, the panel, the totals, then the tokens.

## Three layouts

The switch at the right of the controls changes how the same tokens are laid out.

| Layout | What it is |
| --- | --- |
| Cards | One card to a token, with everything this page knows about it. |
| Grid | Small tiles, so more tokens fit on a screen. |
| Table | One row to a token, with a column for each figure. On a narrow screen the less important columns are left out. |

On a phone the table is a list of strips. Each has the artwork, the ticker, the name, the small chart, and the market cap over the 24-hour change. The line under a strip is its progress to graduation: the further along the curve, the longer the lit part. The same progress is written before the name, as a percentage or as **Migrating** or **Graduated**.

Your choice is kept in this browser. A first visit sees cards, on any screen.

## Ordering

| Order | What comes first |
| --- | --- |
| Trending | The most traded over the last 24 hours. Tokens that did not trade in that time follow, the most traded since launch first. |
| New | The most recently launched. |
| Volume | The most traded since launch. |
| Market cap | The highest price times current supply. |
| Graduating | The curves closest to their target. |

In the table, the headings **Market cap**, **Volume**, **Graduation** and **Age** set the same orders. On a phone the **Market cap** order is written **Cap**.

Tokens priced in different [pair tokens](/docs/pairs) are compared at a fixed rate against SOL, not at live prices, so across pairs the order by size and by volume is approximate. When more than one pair is in use, a row of pair buttons next to the order narrows the list to one of them. On a narrow screen the order and the pairs share one row that scrolls sideways; the edge that fades has more behind it.

## Searching

Type a ticker, part of a name, or the beginning of a mint address. The search covers the whole list, not just the page on screen, and it ignores capital letters. Pressing `/` puts the cursor in the search box.

## Pages

The list never shows more than {{page_size}} tokens at once. Under it, the pager has **Prev** and **Next**, the page numbers, and a line that says which tokens you are looking at, for example `Page 2 of 3 · 25–48 of 57`.

The address bar follows what you see. A page, an order and a search can all be bookmarked or shared, and the browser's Back button steps back through the pages and orders you chose.

## What a card shows

- The artwork, the ticker and the name.
- What it is priced in, as a small mark at the foot of the card. Every amount on the card is in that [pair token](/docs/pairs).
- The change in price over the last 24 hours. A rise is a filled mark with a triangle pointing up; a fall is a hollow mark with a triangle pointing down. For a token launched less than a day ago it is the change since launch.
- A small chart of the price over the same stretch of time.
- Market cap, the volume of the last 24 hours, what the curve holds, and price. The table has a column for everything traded since the token's launch. A very small price is written short: `0.0₆113` is a zero, a point, six more zeros and then 113. A large amount is written short as well: `79.7K` is 79,700 and `1.23M` is 1,230,000. Where a card is narrow the volume is written without its pair token, which stands beside the market cap. A token's own page writes its spot price the same short way; the chart beside it has every digit.
- Progress to graduation, as a ring that closes as the curve fills. A token that has left its curve says **Migrating** or **Graduated** instead of a percentage.
- The fee tier. A token whose creator fees run through [fee modules](/docs/fee-modules) says so, and a token with burned supply says how much.
- How long ago it was launched.

Artwork is shown in black and white in the list and in the panel beside the map, and in colour under the pointer. The lists of the analytics page and of the Rings explorer do the same. On the token's own page it is always in colour, and so are the tokens you hold in your wallet.

The list refreshes about every 15 seconds while the tab is visible. Figures change in place, and one that moved is lit for a moment.

## Where the numbers come from

Prices, reserves and supply are read from chain: the Meteora pool and the token's mint.

Volume is worked out from fees. A token's fee is one rate for its whole life and is always taken in its pair token, so the fees its curve and its pool have collected, divided by that rate, are what has been traded. Both pools keep that count on chain from the first trade, the creator's first buy included, so the total is right for a token however late this site first saw it, and it keeps counting through graduation. It is cut off, not rounded up. The order called Trending uses the same count over the last 24 hours, which does come from this server's own records. The chart and the 24-hour change come from price points this site's server records for each token, one every five minutes and more often while the price is moving.

## Why there are no holder counts

Balances kept in Rings sit in one pooled account, and who owns what inside it is encrypted. Any holder count would only count the wallets that hold a token the ordinary, public way, and would be wrong. So none is shown.

## What is listed

Only tokens launched on one of this platform's three fee tiers. A token made on other terms does not appear, even if it trades on Meteora.
