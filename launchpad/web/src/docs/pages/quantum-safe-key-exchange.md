How your browser's connection to this site is keyed, what that protects, and what it leaves exactly as it was.

## What it is

Every page and every request between your browser and this site travels over an encrypted connection. The key for it is agreed as the connection opens. With a browser that offers the hybrid, it is agreed two ways at once:

- **X25519**, the method the web has relied on for years.
- **ML-KEM-768**, a method NIST standardised in 2024 as FIPS 203, built to hold against quantum computers.

Both results go into the key. The pair has a name, `X25519MLKEM768`, and it is called a hybrid: to read the connection, somebody would have to break both halves.

> [!NOTE] Why now
> Encrypted traffic can be recorded today and kept. If a quantum computer one day breaks the ordinary key exchange, a recording that relied on it alone can be opened. A recording of a connection keyed with the hybrid is built to stay closed.

## What a recording of the connection shows

:::observer A recording of a connection keyed with the hybrid, opened years from now
Which pages you opened and which tokens you looked at | hidden | PROTECTED
Which wallet addresses your browser asked about | hidden | PROTECTED
What this site relayed for you to Solana and to Rings | hidden | PROTECTED
That your network address connected to this site, when, and how much data moved | public | VISIBLE
:::

The middle rows are why this matters here more than on most sites. While a wallet looks for its notes it asks which addresses have activity, and to anyone who can read those questions they say which addresses are yours. See [Keys, proofs and the server](/docs/keys-and-proofs).

## What it does not cover

| Not covered | Why |
| --- | --- |
| **Your wallet and your transactions** | Solana accepts transactions signed with Ed25519, which a large enough quantum computer could forge. Changing that is for the Solana network to do, not for this site. |
| **What is private on chain** | Balances and amounts are hidden by the cryptography of Solana Privacy Rings. That is not this key exchange, and this key exchange does not make it quantum-safe. [What is private](/docs/what-is-private) reads the same as before. |
| **This site's certificate** | It is what proves to your browser that this is the real site, and like certificates everywhere it is signed the ordinary way. A recording cannot use that later. Somebody with a quantum computer at the moment you connect could. |
| **Your device** | Malware, a browser extension, or a copy of this site at another address can read what you type. |
| **The rest of the way** | Your connection ends at the edge of this site's hosting. What you ask for goes on over two more connections, and this key exchange is not theirs. See below. |
| **What this site's server and Helius see** | The same as before. A key exchange keeps a connection from people outside it, not from the two ends of it. |

## The rest of the way

Your browser talks to this site and to nothing else. Its connection ends at the edge of this site's hosting, which is Cloudflare's. What it asks for then goes on over two more connections, each with a key exchange of its own.

**From the edge to this site's server.** That connection is between Cloudflare and Render, the two companies that host this site. This site does not choose how it is keyed and has no way to read it back, so it says nothing about it.

**From this site's server to Helius.** What your browser asks of Solana and of Rings is passed on by this site's server, over a connection the server opens itself.

{{upstream_kex_sentence}}

## Seeing it for yourself

The notice you accepted when you first came here reads your own connection back and shows the name of its key exchange. Open it again from the foot of any page, under **Quantum-safe key exchange**.

It says one of three things:

- **In use**, with the name `X25519MLKEM768`. Your browser and this site used the hybrid.
- **Not in use**, with a name such as `X25519`. The hybrid was not agreed, most often because the browser does not offer it. The site works the same, and the connection is encrypted the ordinary way.
- **Not read**. The page could not find out, and says nothing either way.

Your browser can tell you too. In Chrome or Edge, open the developer tools and choose **Security**, which newer versions call **Privacy and security**. The connection's key exchange is named there.

## If it says not in use

Update your browser. Chrome and Edge have offered the hybrid since version 131, Firefox since version 132, and Safari since version 26, which came with iOS 26 and macOS 26. Brave, Opera and other browsers built on Chrome's engine follow it.

A network that opens encrypted traffic to inspect it, as some workplaces do, can also take the hybrid away: the connection is then keyed between you and that network's equipment, not between you and this site.

## What it is not

It is not a claim that anything on this site holds against a quantum computer, except a recording of your connection to it. ML-KEM is new, which is why the older method stays in the key: if one of the two is ever broken, the other still holds. None of it is a promise that nothing can go wrong. See [Risks](/docs/risks).
