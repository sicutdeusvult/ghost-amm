"""A single encrypted request and reply per private TCP connection. Synthetic lab only."""
import hashlib
import json
import os
import re
import socket
import socketserver
import struct
import threading
from contextlib import contextmanager

from cryptography.hazmat.primitives.ciphers.aead import AESGCM

ROLES = ('prover', 'signer', 'vault')
PORT = 10000
MAX_FRAME = 128 * 1024
MAGIC = b'ghost/render-rehearsal/v1\x00'


def require(ok):
    if not ok:
        raise ValueError('lab check failed')


def exact(sock, count):
    require(0 < count <= MAX_FRAME)
    out = bytearray()
    while len(out) < count:
        chunk = sock.recv(count - len(out))
        if not chunk:
            raise ConnectionError('closed')
        out.extend(chunk)
    return bytes(out)


def send(sock, cipher, context, payload):
    require(type(payload) is dict)
    raw = json.dumps(payload, sort_keys=True, separators=(',', ':'), allow_nan=False).encode()
    nonce = os.urandom(12)
    frame = nonce + cipher.encrypt(nonce, raw, context)
    require(len(frame) <= MAX_FRAME)
    sock.sendall(struct.pack('!I', len(frame)) + frame)
    return hashlib.sha256(frame).digest()


def unique(rows):
    obj = dict(rows)
    require(len(rows) == len(obj))
    return obj


def receive(sock, cipher, context):
    size, = struct.unpack('!I', exact(sock, 4))
    require(28 < size <= MAX_FRAME)
    frame = exact(sock, size)
    raw = cipher.decrypt(frame[:12], frame[12:], context)
    value = json.loads(raw.decode('utf8'), object_pairs_hook=unique,
                       parse_constant=lambda _: require(False))
    require(type(value) is dict)
    return value, hashlib.sha256(frame).digest()


class Link:
    """Bind the service, build, direction, per-connection challenge and exact request."""
    def __init__(self, role, revision, secret):
        require(role in ROLES and re.fullmatch('[a-f0-9]{40}', revision))
        require(type(secret) is bytes and len(secret) == 32)
        self.prefix = MAGIC + role.encode() + b'\0' + revision.encode()
        self.cipher = AESGCM(secret)

    def call(self, endpoint, payload):
        # No proxy, redirects, automatic replay or connection reuse.
        with socket.create_connection(endpoint, timeout=8) as sock:
            context = self.prefix + exact(sock, 32)
            digest = send(sock, self.cipher, context + b'Q', payload)
            sock.settimeout(620)
            answer, _ = receive(sock, self.cipher, context + b'A' + digest)
            return answer

    def serve(self, sock, process):
        sock.settimeout(8)
        challenge = os.urandom(32)
        sock.sendall(challenge)
        context = self.prefix + challenge
        req, digest = receive(sock, self.cipher, context + b'Q')
        reply = process(req)
        send(sock, self.cipher, context + b'A' + digest, reply)


class PrivateServer(socketserver.ThreadingTCPServer):
    """Bound unauthenticated work and serialize calls to the single writer or prover."""
    allow_reuse_address = True
    daemon_threads = False
    request_queue_size = 12

    def __init__(self, address, link, handler):
        self.slots = threading.BoundedSemaphore(8)
        self.op = threading.Lock()
        self.link = link
        self.handler = handler
        super().__init__(address, Request)
        self.timeout = .5

    def process_request(self, request, client_address):
        if not self.slots.acquire(blocking=False):
            self.shutdown_request(request)
            return
        try:
            super().process_request(request, client_address)
        except BaseException:
            self.slots.release()
            raise

    def process_request_thread(self, request, client_address):
        try:
            super().process_request_thread(request, client_address)
        finally:
            self.slots.release()

    def handle_error(self, request, client_address):
        # Unauthenticated traffic (including TCP health checks) is silent.
        pass

    def execute(self, payload):
        if not self.op.acquire(blocking=False):
            raise RuntimeError('busy')
        try:
            return self.handler(payload)
        finally:
            self.op.release()


class Request(socketserver.BaseRequestHandler):
    def handle(self):
        self.server.link.serve(self.request, self.server.execute)


@contextmanager
def local_service(link, handler):
    """Run the same wire protocol on an ephemeral loopback port in tests."""
    with PrivateServer(('127.0.0.1', 0), link, handler) as server:
        thread = threading.Thread(target=server.serve_forever, kwargs={'poll_interval': .05})
        thread.start()
        try:
            yield lambda payload: link.call(server.server_address, payload)
        finally:
            server.shutdown()
            thread.join()
