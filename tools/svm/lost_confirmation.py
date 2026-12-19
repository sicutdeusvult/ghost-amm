"""One disposable validator, one acknowledged V1 send, no confirmation reply."""
from base64 import b64decode
from contextlib import contextmanager
from http.server import BaseHTTPRequestHandler, HTTPServer
import json
import signal
import threading

from solders.signature import Signature
from rehearse import check


READS = {'getGenesisHash', 'getSlot', 'getAccountInfo', 'getLatestBlockhash', 'getBlock',
         'getTransaction', 'getSignaturesForAddress'}


class Cut:
    """Bind the interruption to a child we launched and its exact signed bytes."""
    def __init__(self, ledger, validate):
        check(ledger.verified, 'Local validator identity required')
        self.ledger, self.validate = ledger, validate
        self.proc = self.wire = self.signature = None
        self.attached = threading.Event()
        self.stopped = threading.Event()
        self.failed = False

    def attach(self, proc):
        check(self.proc is None and proc.poll() is None, 'Expected one live child')
        self.proc = proc
        self.attached.set()

    def request(self, method, params):
        check(self.attached.wait(5) and not self.failed and self.proc.poll() is None,
              'No active test child')
        if self.signature is not None:
            # hand_in accepted the exact signature. The very next request must
            # be Node::became for it. Never forward this poll to the ledger.
            check(method == 'getSignatureStatuses' and params == [[self.signature]],
                  'Unexpected request after transaction submission')
            return self.stop_child()
        if method in READS:
            return self.ledger.rpc(method, params)
        check(method == 'sendTransaction' and len(params) == 2 and
              params[1] == dict(encoding='base64', preflightCommitment='confirmed', maxRetries=0),
              'Unexpected worker submission')
        raw = b64decode(params[0], validate=True)
        check(190 <= len(raw) <= 4096 and raw[:3] == bytes([129, 1, 0]), 'Expected signed V1 transaction')
        name = str(Signature.from_bytes(raw[-64:]))
        self.validate(raw, name)
        return self.handoff(method, params, name, raw)

    def stop_child(self):
        self.proc.kill()
        check(self.proc.wait(timeout=5) == -signal.SIGKILL, 'Expected interrupted child')
        self.stopped.set()

    def handoff(self, method, params, name, raw):
        check(self.ledger.rpc(method, params) == name, 'Local submission signature mismatch')
        self.signature, self.wire = name, raw
        return name

    def verify(self):
        check(self.stopped.wait(5) and not self.failed and self.signature and self.wire
              and self.proc.returncode == -signal.SIGKILL, 'Missing confirmation interruption')

    def reconcile(self, name, raw):
        self.verify()
        check((name, raw) == (self.signature, self.wire), 'Ledger did not return the interrupted transaction')


class Finish(Cut):
    """Allow one handoff, finality polling and a single finalized receipt lookup."""
    receipt = None

    def request(self, method, params):
        if self.signature is None:
            return super().request(method, params)
        check(self.proc.poll() is None and not self.failed and self.receipt is None,
              'Unexpected RPC after finality')
        if method == 'getSignatureStatuses' and params == [[self.signature]]:
            return self.ledger.rpc(method, params)
        check(method == 'getTransaction' and params == [self.signature, {
              'commitment': 'finalized', 'encoding': 'base64', 'maxSupportedTransactionVersion': 1}],
              'Unexpected RPC or repeated submission')
        self.receipt = self.ledger.rpc(method, params)
        check(self.receipt and self.receipt['meta']['err'] is None
              and b64decode(self.receipt['transaction'][0], validate=True) == self.wire,
              'Failed to recover the original deposit')
        return self.receipt

    def verify(self):
        check(self.proc.returncode == 0 and not self.failed and self.receipt is not None,
              'Uninterrupted sender did not finalize')


class Withhold(Cut):
    """Negative control. Stop the sender before the first send reaches Agave."""
    def handoff(self, method, params, name, raw):
        self.signature, self.wire = name, raw
        self.stop_child()


class Restart(Cut):
    """Observe every restarted RPC. Even rebroadcast of identical bytes fails."""
    def __init__(self, ledger):
        super().__init__(ledger, None)
        self.reads = self.attempts = 0
        self.resumed = False

    def request(self, method, params):
        check(self.attached.wait(5) and not self.failed and self.proc.poll() is None,
              'No active restart child')
        if method in READS or method == 'getSignatureStatuses':
            self.reads += 1
        else:
            if not self.resumed:
                self.attempts += 1
            check(self.resumed and method == 'sendTransaction', 'Unexpected RPC during restart')
        return self.ledger.rpc(method, params)

    def verify(self):
        check(self.reads and not self.failed and not self.attempts, 'Restart was not read-only')

    def resume(self):
        self.verify()
        check(not self.resumed, 'Already resumed')
        self.resumed = True


def interrupt(ledger, validate):
    return proxy(Cut(ledger, validate))


@contextmanager
def proxy(cut):
    from validator import check_isolation
    check_isolation()

    class Handler(BaseHTTPRequestHandler):
        def log_message(self, *args):
            pass

        def do_POST(self):
            try:
                self.connection.settimeout(10)
                size = int(self.headers['Content-Length'])
                check(self.path == '/' and 0 < size <= 16384, 'Invalid local test request')
                req = json.loads(self.rfile.read(size))
                check(req['jsonrpc'] == '2.0' and type(req['id']) is int
                      and isinstance(req['params'], list), 'Malformed worker RPC')
                value = cut.request(req['method'], req['params'])
                if cut.stopped.is_set():
                    return
                body = json.dumps(dict(id=req['id'], jsonrpc='2.0', result=value)).encode()
                self.send_response(200)
                self.send_header('Content-Type', 'application/json')
                self.send_header('Content-Length', str(len(body)))
                self.end_headers()
                self.wfile.write(body)
            except Exception:
                cut.failed = True
                self.send_error(500, 'Isolated RPC stopped')

    with HTTPServer(('127.0.0.1', 0), Handler) as server:
        cut.port = server.server_port
        thread = threading.Thread(target=server.serve_forever, args=(0.05,), daemon=True)
        thread.start()
        try:
            yield cut
            cut.verify()
        finally:
            server.shutdown()
            thread.join(5)
