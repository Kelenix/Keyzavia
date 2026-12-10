// Signatures of the billing functions (ADR-043, ADR-044): ECDSA P-256 with SHA-256 through Web
// Crypto, which Deno and Node share. No Deno API here: tested with `npm run test:functions`.

const encoder = new TextEncoder();
const decoder = new TextDecoder();
const ECDSA = { name: 'ECDSA', namedCurve: 'P-256' };
const SIGNATURE = { name: 'ECDSA', hash: 'SHA-256' };

/** Base64url without padding; [decode] also reads standard base64. */
export const base64url = {
  encode(bytes: Uint8Array): string {
    let binary = '';
    for (const byte of bytes) binary += String.fromCharCode(byte);
    return btoa(binary).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
  },
  decode(text: string): Uint8Array {
    const base64 = text.replace(/-/g, '+').replace(/_/g, '/').replace(/=+$/, '');
    const binary = atob(base64 + '='.repeat((4 - (base64.length % 4)) % 4));
    return Uint8Array.from(binary, (char) => char.charCodeAt(0));
  },
};

export async function sha256Hex(text: string): Promise<string> {
  const digest = new Uint8Array(await crypto.subtle.digest('SHA-256', encoder.encode(text)));
  return Array.from(digest, (byte) => byte.toString(16).padStart(2, '0')).join('');
}

/** ECDSA signature as Google and Java write it (DER) → as Web Crypto reads it (r || s). */
export function derToRaw(der: Uint8Array): Uint8Array {
  if (der[0] !== 0x30) throw new Error('not a DER signature');
  let offset = der[1] & 0x80 ? 2 + (der[1] & 0x7f) : 2;
  const raw = new Uint8Array(64);
  for (const half of [0, 1]) {
    if (der[offset] !== 0x02) throw new Error('not a DER signature');
    const length = der[offset + 1];
    let value = der.subarray(offset + 2, offset + 2 + length);
    while (value.length > 32 && value[0] === 0) value = value.subarray(1);
    if (value.length > 32) throw new Error('not a P-256 signature');
    raw.set(value, half * 32 + 32 - value.length);
    offset += 2 + length;
  }
  return raw;
}

/** The reverse of [derToRaw], for the local AdMob simulation. */
export function rawToDer(raw: Uint8Array): Uint8Array {
  const integer = (bytes: Uint8Array): number[] => {
    let value = bytes;
    while (value.length > 1 && value[0] === 0 && value[1] < 0x80) value = value.subarray(1);
    return [0x02, value.length + (value[0] >= 0x80 ? 1 : 0), ...(value[0] >= 0x80 ? [0] : []), ...value];
  };
  const body = [...integer(raw.subarray(0, 32)), ...integer(raw.subarray(32))];
  return Uint8Array.from([0x30, body.length, ...body]);
}

export const importPrivateKey = (pkcs8: string): Promise<CryptoKey> =>
  crypto.subtle.importKey('pkcs8', base64url.decode(pkcs8), ECDSA, true, ['sign']);

export const importPublicKey = (spki: string): Promise<CryptoKey> =>
  crypto.subtle.importKey('spki', base64url.decode(spki), ECDSA, true, ['verify']);

/** The public half of a private key imported by [importPrivateKey]. */
export async function publicKeyOf(privateKey: CryptoKey): Promise<CryptoKey> {
  const { kty, crv, x, y } = await crypto.subtle.exportKey('jwk', privateKey);
  return crypto.subtle.importKey('jwk', { kty, crv, x, y }, ECDSA, true, ['verify']);
}

export async function spkiOf(publicKey: CryptoKey): Promise<string> {
  return base64url.encode(new Uint8Array(await crypto.subtle.exportKey('spki', publicKey)));
}

/** Raw (r || s) signature of [data]. */
export async function sign(data: string, key: CryptoKey): Promise<Uint8Array> {
  return new Uint8Array(await crypto.subtle.sign(SIGNATURE, key, encoder.encode(data)));
}

/** Checks a raw (r || s) signature; false for any malformed input. */
export async function verify(data: string, signature: Uint8Array, key: CryptoKey): Promise<boolean> {
  try {
    return await crypto.subtle.verify(SIGNATURE, key, signature, encoder.encode(data));
  } catch {
    return false;
  }
}

/** Compact JWS signed with ES256 (`header.payload.signature`). */
export async function signJws(payload: unknown, key: CryptoKey, kid: string): Promise<string> {
  const part = (value: unknown) => base64url.encode(encoder.encode(JSON.stringify(value)));
  const unsigned = `${part({ alg: 'ES256', typ: 'JWT', kid })}.${part(payload)}`;
  return `${unsigned}.${base64url.encode(await sign(unsigned, key))}`;
}

/** The payload of a JWS made by [signJws] with the private half of [key]; null if it is not. */
export async function verifyJws(token: string, key: CryptoKey): Promise<Record<string, unknown> | null> {
  const parts = token.split('.');
  if (parts.length !== 3) return null;
  try {
    const header = JSON.parse(decoder.decode(base64url.decode(parts[0])));
    if (header.alg !== 'ES256') return null;
    if (!(await verify(`${parts[0]}.${parts[1]}`, base64url.decode(parts[2]), key))) return null;
    const payload = JSON.parse(decoder.decode(base64url.decode(parts[1])));
    return payload && typeof payload === 'object' ? payload : null;
  } catch {
    return null;
  }
}
