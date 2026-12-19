/** Bind one short-lived permit to the ciphertext the SDK already constructed. */
export async function ticketedFetch(origin: string, input: RequestInfo | URL, init?: RequestInit): Promise<Response> {
  const url = new URL(input instanceof Request ? input.url : input, origin);
  const prefix = '/api/helius/v1/spr';
  if (init?.method !== 'POST' || url.origin !== origin || !url.pathname.startsWith(prefix + '/prove/')) {
    return fetch(input, init);
  }
  if (!(init.body instanceof Uint8Array)) throw new Error('Expected an encrypted proof request.');
  const hash = await crypto.subtle.digest('SHA-256', new Uint8Array(init.body));
  const digest = Array.from(new Uint8Array(hash), byte => byte.toString(16).padStart(2, '0')).join('');
  const permit = await fetch(origin + '/api/proof-ticket', {
    method: 'POST', redirect: 'error', signal: init.signal, cache: 'no-store',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ route: url.pathname.slice(prefix.length), digest }),
  });
  if (!permit.ok) return permit;
  const { ticket } = await permit.json();
  if (typeof ticket !== 'string' || !/^[0-9a-f]{64}$/.test(ticket)) throw new Error('Invalid proof permit.');
  const headers = new Headers(init.headers);
  headers.set('x-proof-ticket', ticket);
  return fetch(input, { ...init, headers, redirect: 'error' });
}
