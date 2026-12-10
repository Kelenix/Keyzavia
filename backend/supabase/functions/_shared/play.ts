// Google Play purchase checks (ADR-043): the Google Play Developer API in production, the local
// simulation in development. No Deno API here: tested with `npm run test:functions`.
import { base64url, signJws, verifyJws } from './crypto.ts';

/** What the store says about a one-time purchase (fields of the API's ProductPurchase). */
export type PlayPurchase = {
  /** 0 purchased, 1 cancelled, 2 pending. */
  purchaseState: number;
  /** 0 not yet acknowledged, 1 acknowledged. */
  acknowledgementState: number;
  orderId?: string;
  purchaseTimeMillis: string;
  /** Absent for a real purchase, 0 for a licence tester's test purchase. */
  purchaseType?: number;
};

export type Environment = 'production' | 'test' | 'mock';

export interface PlayStore {
  /** Null when the store does not know this token for this product. */
  purchase(productId: string, token: string): Promise<PlayPurchase | null>;
  acknowledge(productId: string, token: string): Promise<void>;
  environment(purchase: PlayPurchase): Environment;
}

type ServiceAccount = { client_email: string; private_key: string; token_uri?: string };

const API = 'https://androidpublisher.googleapis.com/androidpublisher/v3/applications';
const SCOPE = 'https://www.googleapis.com/auth/androidpublisher';
const encoder = new TextEncoder();

/** An OAuth access token for the service account (JWT bearer grant, RS256). */
async function accessToken(account: ServiceAccount, fetcher: typeof fetch, now: number): Promise<string> {
  const pem = account.private_key.replace(/-----[A-Z ]+-----/g, '').replace(/\s+/g, '');
  const key = await crypto.subtle.importKey(
    'pkcs8',
    base64url.decode(pem),
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const audience = account.token_uri ?? 'https://oauth2.googleapis.com/token';
  const part = (value: unknown) => base64url.encode(encoder.encode(JSON.stringify(value)));
  const unsigned = `${part({ alg: 'RS256', typ: 'JWT' })}.${
    part({ iss: account.client_email, scope: SCOPE, aud: audience, iat: now, exp: now + 3600 })
  }`;
  const signature = new Uint8Array(await crypto.subtle.sign('RSASSA-PKCS1-v1_5', key, encoder.encode(unsigned)));
  const res = await fetcher(audience, {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion: `${unsigned}.${base64url.encode(signature)}`,
    }),
  });
  if (!res.ok) throw new Error(`play oauth ${res.status}`);
  return (await res.json()).access_token;
}

/** The Google Play Developer API, with a service account given as base64 JSON. */
export function googlePlay(packageName: string, serviceAccount: string, fetcher: typeof fetch = fetch): PlayStore {
  const account: ServiceAccount = JSON.parse(new TextDecoder().decode(base64url.decode(serviceAccount)));
  let cached: { token: string; until: number } | null = null;
  async function call(path: string, init: RequestInit = {}): Promise<Response> {
    const now = Math.floor(Date.now() / 1000);
    if (!cached || cached.until <= now) cached = { token: await accessToken(account, fetcher, now), until: now + 3000 };
    return fetcher(`${API}/${encodeURIComponent(packageName)}/${path}`, {
      ...init,
      headers: { Authorization: `Bearer ${cached.token}`, 'Content-Type': 'application/json' },
    });
  }
  const tokenPath = (productId: string, token: string) =>
    `purchases/products/${encodeURIComponent(productId)}/tokens/${encodeURIComponent(token)}`;
  return {
    async purchase(productId, token) {
      const res = await call(tokenPath(productId, token));
      // Unknown or malformed token, or a token of another product.
      if (res.status === 400 || res.status === 404 || res.status === 410) return null;
      if (!res.ok) throw new Error(`play purchase ${res.status}`);
      return await res.json();
    },
    async acknowledge(productId, token) {
      const res = await call(`${tokenPath(productId, token)}:acknowledge`, { method: 'POST', body: '{}' });
      if (!res.ok) throw new Error(`play acknowledge ${res.status}`);
    },
    environment: (purchase) => (purchase.purchaseType === 0 ? 'test' : 'production'),
  };
}

/** Claims of a simulated purchase token. */
export type MockClaims = { productId: string; orderId: string; purchaseTime: number; account: string };

export const MOCK_TOKEN_PREFIX = 'mock.';

/** A purchase token of the local simulation: `mock.` and a JWS signed with the simulation key. */
export async function mockToken(claims: MockClaims, privateKey: CryptoKey): Promise<string> {
  return MOCK_TOKEN_PREFIX + await signJws(claims, privateKey, 'mock-play');
}

/** The local Google Play simulation: accepts the tokens made by [mockToken], already acknowledged by nobody. */
export function mockPlay(publicKey: CryptoKey): PlayStore {
  return {
    async purchase(productId, token) {
      if (!token.startsWith(MOCK_TOKEN_PREFIX)) return null;
      const claims = await verifyJws(token.slice(MOCK_TOKEN_PREFIX.length), publicKey) as MockClaims | null;
      if (!claims || claims.productId !== productId) return null;
      return {
        purchaseState: 0,
        acknowledgementState: 0,
        orderId: claims.orderId,
        purchaseTimeMillis: String(claims.purchaseTime),
      };
    },
    acknowledge: () => Promise.resolve(),
    environment: () => 'mock',
  };
}
