# Private worker control

The [listener candidate](host/door.rs) is for an isolated worker and a
trusted local supervisor. The [archived listener](../../engine/host/src/door.rs)
remains unchanged for reproducing historical builds. Neither listener
authorizes production settlement.

## Provisioning

1. Use an isolated Linux x86-64 network namespace. Set the bind argument
   to a numeric loopback socket such as `127.0.0.1:0`. Keep browsers,
   public proxies and untrusted local peers outside the namespace.
2. Have a secret manager generate 32 random bytes and emit 64 lowercase
   hexadecimal characters with an optional final LF. Use a separate token
   for each worker. Never use a wallet or signing key. Mount a regular
   file owned by the worker's effective UID, with one link and mode 0400
   or 0600. Keep it outside durable state, repository, backups and logs.
   Protect the parent directories from any other writer.
3. Set `GHOST_DOOR_TOKEN_FILE` to its canonical absolute path. The
   listener requires Linux procfs and checks file metadata before reading.
   Missing, linked or malformed credentials stop startup. The listener
   keeps a digest in memory. Change the token by stopping traffic,
   reconciling outstanding work, installing the new credential and
   restarting the fenced worker and its supervisor together.
4. Send one HTTP/1.1 request per connection. Include the literal listener
   address and port in `Host`, plus `Authorization: Bearer <token>` on every
   request. For POST supply a single decimal `Content-Length` and a JSON
   object. Do not send chunked or browser requests. Keep the token out
   of URLs, command lines, diagnostics and the web application.

## Failure behavior

The listener admits up to 64 connections or outstanding jobs, with an
8 KiB header limit and 16 KiB request body limit. Reading and writing
have separate ten-second deadlines. Each dispatched request waits up to
220 seconds for its reply. The slot stays occupied while an action is
still queued or the worker holds its response channel.

A 401 rejects credentials. A 503 indicates unavailable capacity or a closed
queue. A 504, disconnect or caller timeout after dispatch leaves the action's
outcome uncertain. Stop intake and reconcile the original signature,
spends, balances and finalized market state before proceeding. Never
automatically repeat a write. Even a status request may advance local state.

This shared credential gives the caller access to all seven routes.
The supervisor must independently authorize users, limit rates and
exposure, enforce the intake stop and protect its secret. The socket
has no TLS and provides no protection from other processes with the
same UID or from host administrators. An automatic worker timer runs
independently of HTTP authentication. Keep the timer off in recovery.
