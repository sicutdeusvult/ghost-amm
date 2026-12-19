import type { Response } from 'express';

// Allow 15 seconds for the bounded reply to leave Node's outgoing queue.
// Progress on the socket must not extend this deadline.
const DRAIN_MS = 15_000;

/** Call once after the upstream work has stopped, even on failure. */
export function releaseAfterDrain(response: Response, release: () => void): void {
  if (response.writableFinished || response.closed || response.destroyed ||
      (!response.headersSent && !response.writableEnded)) {
    release();
    return;
  }

  function done() {
    clearTimeout(deadline);
    response.off('finish', done);
    response.off('close', done);
    release();
  }
  const deadline = setTimeout(() => {
    // A pipelined response can still be waiting for its socket assignment.
    // Tear down the underlying connection as well as the pending response.
    if (response.writableFinished || response.closed) return done();
    if (!response.socket) response.req.socket.destroy();
    response.destroy();
  }, DRAIN_MS);
  deadline.unref();
  response.once('finish', done);
  response.once('close', done);
}
