"""V68A: the bridge between the harness and the local validator. LOCAL TEST ONLY.

The harness speaks in lines of hex; a validator speaks JSON-RPC with base58 and base64. This program translates,
and does nothing else: it holds no key, builds no transaction, signs nothing and decides nothing. It talks to one
loopback address only. The transactions it passes on are of version 1: one byte 0x81, the message, and the
signatures after it. The service does not talk through this program any more: it asks the validator itself.

  bridge.py genesis <accounts.tsv> <folder>        writes the starting accounts as the validator reads them
  bridge.py ready <http://127.0.0.1:port> <pid>    waits until the validator answers, and says what it is
  bridge.py serve <http://127.0.0.1:port> <file>   answers the commands below, one a line, until QUIT

  SLOT                        the newest confirmed slot
  ACCOUNTS <key> ...          one line an account: NONE, or <owner> <lamports> <data|->
  RENT <size> ...             the lamports that exempt an account of each size from rent
  BLOCKHASH                   a recent blockhash
  HEIGHT                      the last block height a transaction signed now is good for
  SEND <transaction>          hands a signed transaction to the validator as it is, without a trial run first:
                              OK and the last block height the transaction is good for, or !<why not>
  WAIT <signature> <height>   LANDED <slot> <fee> <units> <OK | the error>, or EXPIRED once the height has passed
  FEED <from> <to>            every instruction of every transaction that succeeded in those slots, in the order
                              of the blocks, the validator's own votes left out: a count, then
                              <slot> <program> <data|-> <key>:<signer><writable>,... a line, and after it, for
                              each instruction that one invoked, in the order they ran,
                              + <how deep> <program> <data|-> <key>,...|-
  FINAL <slot> <signature> .. waits until the slot is final, then says of each signature what the final ledger
                              holds: <slot> OK, <slot> ERR or NONE
  VERSION                     the validator's version and the hash of its genesis

What the validator said to SEND, WAIT, FEED, FINAL and VERSION is also written to <file>, as this program heard
it: a record of the ledger that neither the harness nor the service wrote.
"""
import base64, json, os, sys, time, urllib.request
from pathlib import Path

ALPHABET = '123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz'
def b58(b):
    n = int.from_bytes(b, 'big'); out = ''
    while n: n, d = divmod(n, 58); out = ALPHABET[d] + out
    return '1' * (len(b) - len(b.lstrip(b'\x00'))) + out
def unb58(s, size=None):
    n = 0
    for ch in s: n = n * 58 + ALPHABET.index(ch)
    out = b'\x00' * (len(s) - len(s.lstrip('1'))) + n.to_bytes((n.bit_length() + 7) // 8, 'big')
    assert size is None or len(out) == size, f'{s}: {len(out)} bytes, not {size}'
    return out
VOTE = 'Vote111111111111111111111111111111111111111'
VALIDATOR = '4.3.2'

def genesis(table, folder):
    """Each starting account as a file the validator's --account-dir reads."""
    folder = Path(folder); folder.mkdir(parents=True); n = 0
    for line in Path(table).read_text().splitlines():
        key, owner, lamports, data = line.split('\t'); data = b'' if data == '-' else bytes.fromhex(data); address = b58(bytes.fromhex(key))
        account = {'lamports': int(lamports), 'data': [base64.b64encode(data).decode(), 'base64'], 'owner': b58(bytes.fromhex(owner)), 'executable': False, 'rentEpoch': 18446744073709551615}
        (folder / f'{address}.json').write_text(json.dumps({'pubkey': address, 'account': account}, indent=1, sort_keys=True) + '\n'); n += 1
    print(f'GHOST V68A START ACCOUNT FILES WRITTEN count={n}')

class RpcError(Exception):
    def __init__(self, method, error): super().__init__(f'{method}: {json.dumps(error)[:400]}'); self.code = error.get('code')
class Rpc:
    def __init__(self, url):
        assert url.startswith('http://127.0.0.1:'), 'loopback only'
        self.url = url; self.n = 0; self.opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
    def call(self, method, params=None, timeout=60):
        self.n += 1; body = json.dumps({'jsonrpc': '2.0', 'id': self.n, 'method': method, 'params': params or []}).encode()
        with self.opener.open(urllib.request.Request(self.url, data=body, headers={'Content-Type': 'application/json'}), timeout=timeout) as r: reply = json.loads(r.read())
        if reply.get('error') is not None: raise RpcError(method, reply['error'])
        return reply['result']

def ready(url, pid):
    """Waits for the validator this gate started, by its process id, and says what answers: it must be the pinned one."""
    rpc = Rpc(url); pid = int(pid); deadline = time.time() + 180; last = None
    while True:
        try: os.kill(pid, 0)
        except OSError: raise SystemExit('The local validator process exited during startup; see evidence/validator.stdout.txt and ledger/validator.log')
        try:
            if rpc.call('getHealth', timeout=5) == 'ok' and rpc.call('getSlot', [{'commitment': 'confirmed'}], timeout=5) >= 2: break
        except Exception as error: last = error
        if time.time() > deadline: raise SystemExit(f'The local validator did not become healthy in 180 seconds: {last}')
        time.sleep(0.5)
    core = rpc.call('getVersion').get('solana-core')
    if core != VALIDATOR: raise SystemExit(f'The ledger reports validator version {core}; this gate runs only on the pinned Agave {VALIDATOR} validator.')
    print(f"GHOST V68A VALIDATOR READY version={core} genesis={unb58(rpc.call('getGenesisHash'), 32).hex()} slot={rpc.call('getSlot', [{'commitment': 'confirmed'}])}")

def account_line(a):
    if a is None: return 'NONE'
    data = base64.b64decode(a['data'][0]); return f"{unb58(a['owner'], 32).hex()} {a['lamports']} {data.hex() or '-'}"
def error_text(err):
    """What the ledger says of a transaction that failed, without a space in it."""
    return json.dumps(err, separators=(',', ':'), sort_keys=True).replace(' ', '_')
def feed(rpc, first, last):
    """The ledger's own record of slots first..last: what succeeded, in the order of the blocks."""
    lines = []
    for slot in range(first, last + 1):
        for attempt in range(600):
            try:
                block = rpc.call('getBlock', [slot, {'encoding': 'json', 'transactionDetails': 'full', 'rewards': False, 'commitment': 'confirmed', 'maxSupportedTransactionVersion': 1}])
                if block is not None: break
                # No block and no reason: the validator cannot read this block back (the first after a snapshot is one).
                assert attempt < 100, f'the validator does not hand out the block of slot {slot}'
            except RpcError as e:
                if e.code in (-32007, -32009): block = {}; break                  # a slot that was skipped holds nothing
                if e.code not in (-32004, -32014) or attempt == 599: raise        # not there yet: the block is still being stored
            time.sleep(0.1)
        for t in block.get('transactions', []):
            if t['meta']['err'] is not None: continue
            m = t['transaction']['message']; keys = m['accountKeys']; h = m['header']; n = len(keys)
            # The validator's own votes are of the old format. Everything else in these blocks is of version 1,
            # which knows no lookup table: every address a transaction names is in its message.
            if t.get('version') == 'legacy' and all(keys[ix['programIdIndex']] == VOTE for ix in m['instructions']): continue
            assert t.get('version') == 1 and not m.get('addressTableLookups'), f"slot {slot}: a transaction that is neither a vote nor of version 1"
            signers = h['numRequiredSignatures']; writable = lambda j: j < signers - h['numReadonlySignedAccounts'] or signers <= j < n - h['numReadonlyUnsignedAccounts']
            invoked = {g['index']: g['instructions'] for g in t['meta'].get('innerInstructions') or []}
            for at, ix in enumerate(m['instructions']):
                program = keys[ix['programIdIndex']]
                metas = ','.join(f"{unb58(keys[j], 32).hex()}:{int(j < signers)}{int(writable(j))}" for j in ix['accounts'])
                lines.append(f"{slot} {unb58(program, 32).hex()} {unb58(ix['data']).hex() or '-'} {metas}")
                # What that instruction invoked, in the order it ran, each with how deep: the validator's own record.
                for inner in invoked.get(at, []):
                    names = ','.join(unb58(keys[j], 32).hex() for j in inner['accounts'])
                    lines.append(f"+ {inner['stackHeight']} {unb58(keys[inner['programIdIndex']], 32).hex()} {unb58(inner['data']).hex() or '-'} {names or '-'}")
    return lines
def serve(url, transcript):
    rpc = Rpc(url); out = sys.stdout; heard = open(transcript, 'x'); confirmed = {'commitment': 'confirmed'}
    def say(text, keep=False):
        out.write(text + '\n'); out.flush()
        if keep: heard.write(text + '\n'); heard.flush()
    def note(text): heard.write(text + '\n'); heard.flush()
    for line in sys.stdin:
        p = line.split(); cmd = p[0] if p else ''
        if cmd == 'QUIT': say('BYE'); heard.close(); return
        elif cmd == 'SLOT': say(str(rpc.call('getSlot', [confirmed])))
        elif cmd == 'ACCOUNTS':
            for i in range(1, len(p), 50):
                for a in rpc.call('getMultipleAccounts', [[b58(bytes.fromhex(k)) for k in p[i:i + 50]], {'encoding': 'base64', **confirmed}])['value']: say(account_line(a))
        elif cmd == 'RENT': say(' '.join(str(rpc.call('getMinimumBalanceForRentExemption', [int(n)])) for n in p[1:]))
        elif cmd == 'BLOCKHASH': say(unb58(rpc.call('getLatestBlockhash', [confirmed])['value']['blockhash'], 32).hex())
        elif cmd == 'HEIGHT': say(str(rpc.call('getLatestBlockhash', [confirmed])['value']['lastValidBlockHeight']))
        elif cmd == 'SEND':
            raw = bytes.fromhex(p[1]); signature = raw[-64:]
            try:
                height = rpc.call('getLatestBlockhash', [confirmed])['value']['lastValidBlockHeight']
                sent = rpc.call('sendTransaction', [base64.b64encode(raw).decode(), {'encoding': 'base64', 'skipPreflight': True, 'maxRetries': 3}])
                assert sent == b58(signature), 'the validator names another signature than the transaction carries'
                note(f'SEND {signature.hex()} {len(raw)}'); say(f'OK {height}')
            except (RpcError, AssertionError) as e: note(f'SEND {signature.hex()} {len(raw)} REFUSED'); say('!' + ' '.join(str(e).split()))
        elif cmd == 'WAIT':
            signature = bytes.fromhex(p[1]); name = b58(signature); height = int(p[2]); deadline = time.time() + 300
            while True:
                status = rpc.call('getSignatureStatuses', [[name], {'searchTransactionHistory': True}])['value'][0]
                if status is not None and status.get('confirmationStatus') in ('confirmed', 'finalized'):
                    tx = None
                    while tx is None or tx.get('meta') is None:
                        tx = rpc.call('getTransaction', [name, {'encoding': 'json', 'maxSupportedTransactionVersion': 1, **confirmed}])
                        if tx is None or tx.get('meta') is None: time.sleep(0.1)
                    meta = tx['meta']; assert tx['slot'] == status['slot'] and (meta['err'] is None) == (status['err'] is None), 'the validator says two things of one transaction'
                    answer = f"LANDED {tx['slot']} {meta['fee']} {meta.get('computeUnitsConsumed', 0)} {'OK' if meta['err'] is None else error_text(meta['err'])}"
                    note(f'WAIT {signature.hex()} {answer}'); say(answer); break
                if rpc.call('getBlockHeight', [confirmed]) > height + 5 or time.time() > deadline: note(f'WAIT {signature.hex()} EXPIRED'); say('EXPIRED'); break
                time.sleep(0.1)
        elif cmd == 'FEED':
            lines = feed(rpc, int(p[1]), int(p[2])); note(f'FEED {p[1]} {p[2]}'); say(str(len(lines)), True)
            for l in lines: say(l, True)
        elif cmd == 'FINAL':
            while rpc.call('getSlot', [{'commitment': 'finalized'}]) < int(p[1]): time.sleep(0.2)
            note(f'FINAL {p[1]} {len(p) - 2}')
            for i in range(2, len(p), 200):
                names = [b58(bytes.fromhex(s)) for s in p[i:i + 200]]
                for s, status in zip(p[i:i + 200], rpc.call('getSignatureStatuses', [names, {'searchTransactionHistory': True}])['value']):
                    answer = 'NONE' if status is None or status.get('confirmationStatus') != 'finalized' else f"{status['slot']} {'OK' if status['err'] is None else 'ERR'}"
                    note(f'{s} {answer}'); say(answer)
        elif cmd == 'VERSION': say(f"{rpc.call('getVersion')['solana-core']} {unb58(rpc.call('getGenesisHash'), 32).hex()}", True)
        else: say('!not a command')

if __name__ == '__main__':
    if len(sys.argv) == 4 and sys.argv[1] == 'genesis': genesis(sys.argv[2], sys.argv[3])
    elif len(sys.argv) == 4 and sys.argv[1] == 'ready': ready(sys.argv[2], sys.argv[3])
    elif len(sys.argv) == 4 and sys.argv[1] == 'serve': serve(sys.argv[2], sys.argv[3])
    else: sys.exit('usage: bridge.py genesis <accounts.tsv> <folder> | ready <http://127.0.0.1:port> <pid> | serve <http://127.0.0.1:port> <transcript>')
