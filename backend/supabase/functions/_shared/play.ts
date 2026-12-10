// Google Play purchase and subscription checks (ADR-043, ADR-048): the Google Play Developer API.
// The local simulation is in mock-play.ts. No Deno API here: tested with `npm run test:functions`.
import { base64url } from './crypto.ts';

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

/** What the store says about a subscription (fields of the API's SubscriptionPurchaseV2). */
export type PlaySubscription = {
  /** `SUBSCRIPTION_STATE_ACTIVE`, `..._IN_GRACE_PERIOD`, `..._CANCELED`... */
  subscriptionState: string;
  /** Absent while the first payment is pending. */
  startTime?: string;
  latestOrderId?: string;
  /** The token this one replaces (resubscription). */
  linkedPurchaseToken?: string;
  /** `ACKNOWLEDGEMENT_STATE_PENDING` or `ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED`. */
  acknowledgementState: string;
  /** Present for a licence tester's test purchase. */
  testPurchase?: Record<string, never>;
  lineItems: { productId: string; expiryTime?: string; autoRenewingPlan?: { autoRenewEnabled?: boolean } }[];
};

export type Environment = 'production' | 'test' | 'mock';

export interface PlayStore {
  /** Null when the store does not know this token for this product. */
  purchase(productId: string, token: string): Promise<PlayPurchase | null>;
  acknowledge(productId: string, token: string): Promise<void>;
  /** Null when the store does not know this subscription token. */
  subscription(token: string): Promise<PlaySubscription | null>;
  acknowledgeSubscription(productId: string, token: string): Promise<void>;
  environment(purchase: PlayPurchase | PlaySubscription): Environment;
}

/** States of `subscriptions` (ADR-048). */
export type SubscriptionState =
  | 'pending'
  | 'active'
  | 'grace_period'
  | 'on_hold'
  | 'paused'
  | 'canceled'
  | 'expired'
  | 'revoked';

const STATES: Record<string, SubscriptionState> = {
  SUBSCRIPTION_STATE_PENDING: 'pending',
  SUBSCRIPTION_STATE_ACTIVE: 'active',
  SUBSCRIPTION_STATE_IN_GRACE_PERIOD: 'grace_period',
  SUBSCRIPTION_STATE_ON_HOLD: 'on_hold',
  SUBSCRIPTION_STATE_PAUSED: 'paused',
  SUBSCRIPTION_STATE_CANCELED: 'canceled',
  SUBSCRIPTION_STATE_EXPIRED: 'expired',
  SUBSCRIPTION_STATE_PENDING_PURCHASE_CANCELED: 'expired',
};

/** A subscription as the database records it. */
export type SubscriptionRecord = {
  productId: string;
  state: SubscriptionState;
  autoRenewing: boolean;
  startedAt: string;
  expiresAt: string;
  orderId: string | null;
  linkedToken: string | null;
  acknowledged: boolean;
};

/** [sub] in the database's terms; null for a state the API does not define. While a payment is
 * pending, Google gives no dates: [now] stands in for them. */
export function readSubscription(sub: PlaySubscription, now: number): SubscriptionRecord | null {
  const state = STATES[sub.subscriptionState];
  const item = sub.lineItems[0];
  if (!state || !item) return null;
  const startedAt = sub.startTime ?? new Date(now).toISOString();
  return {
    productId: item.productId,
    state,
    autoRenewing: item.autoRenewingPlan?.autoRenewEnabled ?? false,
    startedAt,
    expiresAt: item.expiryTime ?? startedAt,
    orderId: sub.latestOrderId ?? null,
    linkedToken: sub.linkedPurchaseToken ?? null,
    acknowledged: sub.acknowledgementState === 'ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED',
  };
}

/** Event of `subscription_events` for each type of subscription notification (RTDN); the other
 * types (price change, deferral) only bring the state up to date. */
export const SUBSCRIPTION_EVENTS: Record<number, string> = {
  1: 'recovered',
  2: 'renewed',
  3: 'canceled',
  4: 'purchased',
  5: 'on_hold',
  6: 'grace_period',
  7: 'restarted',
  10: 'paused',
  12: 'revoked',
  13: 'expired',
  20: 'pending_purchase_canceled',
};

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
  const tokenPath = (kind: 'products' | 'subscriptions', productId: string, token: string) =>
    `purchases/${kind}/${encodeURIComponent(productId)}/tokens/${encodeURIComponent(token)}`;
  async function acknowledge(path: string): Promise<void> {
    const res = await call(`${path}:acknowledge`, { method: 'POST', body: '{}' });
    if (!res.ok) throw new Error(`play acknowledge ${res.status}`);
  }
  return {
    async purchase(productId, token) {
      const res = await call(tokenPath('products', productId, token));
      // Unknown or malformed token, or a token of another product.
      if (res.status === 400 || res.status === 404 || res.status === 410) return null;
      if (!res.ok) throw new Error(`play purchase ${res.status}`);
      return await res.json();
    },
    acknowledge: (productId, token) => acknowledge(tokenPath('products', productId, token)),
    async subscription(token) {
      const res = await call(`purchases/subscriptionsv2/tokens/${encodeURIComponent(token)}`);
      if (res.status === 400 || res.status === 404 || res.status === 410) return null;
      if (!res.ok) throw new Error(`play subscription ${res.status}`);
      return await res.json();
    },
    acknowledgeSubscription: (productId, token) => acknowledge(tokenPath('subscriptions', productId, token)),
    environment: (purchase) =>
      ('purchaseType' in purchase && purchase.purchaseType === 0) || 'testPurchase' in purchase
        ? 'test'
        : 'production',
  };
}
