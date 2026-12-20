# Private Launchpad adapter

[Stage the router](stage.py) into a fresh directory outside the checkout.
It uses the original Launchpad request and response parsers. The staged
package has no application entry point, listener or web bundle. Building
it leaves the deployed website and closed admission unchanged.

Run as an ordinary Linux user with Node 22.22 or 24, from the repository root.

```bash
set -eu
out=$(mktemp -d)
python3 -I -B ops/settlement/bridge/stage.py "$out/router"
cd "$out/router"
npm ci --ignore-scripts --no-audit --no-fund
npm run build:server
node --test test-bridge.mjs
```

The tests use disposable loopback servers, a random temporary credential,
and simulated mount metadata. They never use a real worker or prover.

## Trusted server integration

Use only in the worker's isolated network namespace. The [server module](loopback.ts)
allows one direct HTTP/1.1 POST to the numeric loopback destination per
call with a 15-second deadline. It admits market, quote, registration,
opening and creator claims. It refuses operator status, work and platform
claims. Keep the existing caller authentication, exposure limits and
governance checks in front of this router. A timeout can leave the outcome
unknown. Reconcile before repeating a write.

* The staged `ghostEngineRouter` takes the existing server URL argument.
  It stays disconnected without the exact URL `http://127.0.0.1:9710`,
  the pinned `GHOST_ENGINE_PROGRAM`, the approved base58 `GHOST_MINT`
  and a valid token. Supply `GHOST_ENGINE_SERVICE_ADDRESS` from the
  approved release and `GHOST_ENGINE_PLATFORM_ADDRESS` from the validated
  values file for the existing public configuration response.
* Provision a separate copy of the [worker door token](../CONTROL.md)
  at `/run/ghost-bridge/door` on tmpfs. The unprivileged trusted server
  account owns that private 0700 directory and single-link regular file,
  mode 0400 or 0600. The server requires no access to the worker's
  credential directory. Keep both copies out of logs, request tracing,
  client bundles, backups and command lines. Rotate together.
* The token grants all seven worker operations to its holder. Only a
  trusted process may access the token or bind the worker port. This
  adapter cannot authenticate a replacement listener, authorize a
  release or connect a separate hosting provider to the worker.
