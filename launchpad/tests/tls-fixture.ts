/**
 * A TLS server for the tests that read a key exchange back, with a
 * certificate made on the spot.
 *
 * Nothing is fetched, no tool is run and no key touches the disk: the key
 * pair is made in memory, the certificate is assembled here byte by byte and
 * signed with it, and both are gone when the test file ends. It is valid for
 * 127.0.0.1 only, for one day.
 */
import { generateKeyPairSync, randomBytes, sign } from 'node:crypto';
import type { AddressInfo } from 'node:net';
import tls from 'node:tls';

/** One DER element: a tag, its length, its contents. */
function der(tag: number, ...contents: Uint8Array[]): Buffer {
  const body = Buffer.concat(contents);
  if (body.length < 0x80) return Buffer.concat([Buffer.from([tag, body.length]), body]);
  const size: number[] = [];
  for (let rest = body.length; rest > 0; rest >>= 8) size.unshift(rest & 0xff);
  return Buffer.concat([Buffer.from([tag, 0x80 | size.length, ...size]), body]);
}

/** An object identifier, from its dotted form. */
function oid(dotted: string): Buffer {
  const [first = 0, second = 0, ...rest] = dotted.split('.').map(Number);
  const bytes = [first * 40 + second];
  for (const part of rest) {
    const chunk = [part & 0x7f];
    for (let more = part >> 7; more > 0; more >>= 7) chunk.unshift((more & 0x7f) | 0x80);
    bytes.push(...chunk);
  }
  return der(0x06, Buffer.from(bytes));
}

function utcTime(at: Date): Buffer {
  const two = (value: number): string => String(value).padStart(2, '0');
  const text = `${two(at.getUTCFullYear() % 100)}${two(at.getUTCMonth() + 1)}${two(at.getUTCDate())}${two(at.getUTCHours())}${two(at.getUTCMinutes())}${two(at.getUTCSeconds())}Z`;
  return der(0x17, Buffer.from(text, 'ascii'));
}

export interface TestIdentity {
  /** The certificate, to hand to the server and, as the one authority to trust, to the client. */
  readonly cert: string;
  /** The private key as text, in memory only. */
  readonly key: string;
}

/** A P-256 key and a certificate for 127.0.0.1, signed with that key. */
export function testIdentity(): TestIdentity {
  const { privateKey, publicKey } = generateKeyPairSync('ec', { namedCurve: 'prime256v1' });
  const ecdsaWithSha256 = der(0x30, oid('1.2.840.10045.4.3.2'));
  const name = der(0x30, der(0x31, der(0x30, oid('2.5.4.3'), der(0x0c, Buffer.from('pcf test', 'utf8')))));
  const now = Date.now();
  const serial = randomBytes(8);
  serial[0] = (serial[0] ?? 0) & 0x7f || 0x01;
  // subjectAltName: the address 127.0.0.1 and nothing else.
  const altName = der(0x30, oid('2.5.29.17'), der(0x04, der(0x30, der(0x87, Buffer.from([127, 0, 0, 1])))));
  const body = der(
    0x30,
    der(0xa0, der(0x02, Buffer.from([2]))),
    der(0x02, serial),
    ecdsaWithSha256,
    name,
    der(0x30, utcTime(new Date(now - 3_600_000)), utcTime(new Date(now + 86_400_000))),
    name,
    publicKey.export({ type: 'spki', format: 'der' }),
    der(0xa3, der(0x30, altName)),
  );
  const signature = sign('sha256', body, privateKey);
  const certificate = der(0x30, body, ecdsaWithSha256, der(0x03, Buffer.from([0]), signature));
  const lines = certificate.toString('base64').match(/.{1,64}/g) ?? [];
  return { cert: `-----BEGIN CERTIFICATE-----\n${lines.join('\n')}\n-----END CERTIFICATE-----\n`, key: privateKey.export({ type: 'pkcs8', format: 'pem' }) as string };
}

export interface TestServer {
  readonly host: '127.0.0.1';
  readonly port: number;
  /** Handshakes this server refused, by the library's own code. */
  readonly refused: string[];
  close(): Promise<void>;
}

/**
 * A TLS server on a free port that offers the key exchanges it is given, in
 * OpenSSL's notation, and no others. `tls12` makes it one that has not heard
 * of TLS 1.3. It accepts a connection and closes it.
 */
export function testServer(identity: TestIdentity, groups: string | 'tls12' | undefined): Promise<TestServer> {
  return new Promise((resolve, reject) => {
    const refused: string[] = [];
    const server = tls.createServer({
      cert: identity.cert,
      key: identity.key,
      ...(groups === 'tls12' ? { maxVersion: 'TLSv1.2' as const } : groups ? { ecdhCurve: groups } : {}),
    });
    server.on('secureConnection', (socket) => {
      socket.on('error', () => undefined);
      socket.end();
    });
    server.on('tlsClientError', (error) => refused.push((error as { code?: string }).code ?? error.message));
    server.once('error', reject);
    server.listen(0, '127.0.0.1', () => {
      resolve({
        host: '127.0.0.1',
        port: (server.address() as AddressInfo).port,
        refused,
        close: () => new Promise<void>((done) => server.close(() => done())),
      });
    });
  });
}
