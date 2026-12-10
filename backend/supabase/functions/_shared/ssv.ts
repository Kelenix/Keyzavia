// AdMob server-side verification of rewarded videos (ADR-046). AdMob calls our URL with the
// reward in the query string, signed (ECDSA P-256, DER) over everything before `&signature=`.
// https://developers.google.com/admob/android/ssv
import { base64url, derToRaw, rawToDer, sign, verify } from './crypto.ts';

export const GOOGLE_SSV_KEYS_URL = 'https://www.gstatic.com/admob/reward/verifier-keys.json';

/** The keys AdMob publishes: `{"keys": [{"keyId": 123, "base64": "<SPKI>"}]}`. */
export type SsvKeys = { keys: { keyId: number; base64: string }[] };

/** The signed part of a callback and its signature; null if the query is not an AdMob callback. */
export function splitSsv(query: string): { content: string; signature: string; keyId: string } | null {
  const at = query.indexOf('&signature=');
  if (at < 0) return null;
  const tail = new URLSearchParams(query.slice(at + 1));
  const signature = tail.get('signature');
  const keyId = tail.get('key_id');
  return signature && keyId ? { content: query.slice(0, at), signature, keyId } : null;
}

/** True when [query] was signed by the key [keyId] of [keys]. */
export async function verifySsv(query: string, keys: Map<string, CryptoKey>): Promise<boolean> {
  const parts = splitSsv(query);
  const key = parts && keys.get(parts.keyId);
  if (!parts || !key) return false;
  try {
    return await verify(parts.content, derToRaw(base64url.decode(parts.signature)), key);
  } catch {
    return false;
  }
}

/** A callback signed like AdMob does, for the local simulation and the tests. */
export async function signSsv(params: Record<string, string>, key: CryptoKey, keyId: number): Promise<string> {
  const content = new URLSearchParams(params).toString();
  const signature = base64url.encode(rawToDer(await sign(content, key)));
  return `${content}&signature=${signature}&key_id=${keyId}`;
}
