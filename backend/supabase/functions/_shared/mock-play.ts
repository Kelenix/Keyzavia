// The local Google Play simulation (development only, ADR-008, ADR-043, ADR-049): signed purchase
// tokens, and subscriptions whose state "on Google's side" it keeps and changes the way Google
// Play does. No Deno API here: tested with `npm run test:functions`.
import { sha256Hex, signJws, verifyJws } from './crypto.ts';
import type { PlayStore, PlaySubscription } from './play.ts';

/** Claims of a simulated purchase token. */
export type MockClaims = { productId: string; orderId: string; purchaseTime: number; account: string };

export const MOCK_TOKEN_PREFIX = 'mock.';

/** A purchase token of the local simulation: `mock.` and a JWS signed with the simulation key. */
export async function mockToken(claims: MockClaims, privateKey: CryptoKey): Promise<string> {
  return MOCK_TOKEN_PREFIX + await signJws(claims, privateKey, 'mock-play');
}

/** The claims of one of the simulation's tokens; null for any other token. */
export async function mockClaims(token: string, publicKey: CryptoKey): Promise<MockClaims | null> {
  if (!token.startsWith(MOCK_TOKEN_PREFIX)) return null;
  return await verifyJws(token.slice(MOCK_TOKEN_PREFIX.length), publicKey) as MockClaims | null;
}

/** Where the simulation keeps its subscriptions, by SHA-256 of their token. */
export interface MockMemory {
  read(key: string): Promise<PlaySubscription | null>;
  write(key: string, subscription: PlaySubscription): Promise<void>;
}

/** The local Google Play simulation: knows the tokens made by [mockToken] and the subscriptions
 * kept in [memory]. */
export function mockPlay(publicKey: CryptoKey, memory: MockMemory): PlayStore {
  return {
    async purchase(productId, token) {
      const claims = await mockClaims(token, publicKey);
      if (!claims || claims.productId !== productId) return null;
      return {
        purchaseState: 0,
        acknowledgementState: 0,
        orderId: claims.orderId,
        purchaseTimeMillis: String(claims.purchaseTime),
      };
    },
    acknowledge: () => Promise.resolve(),
    async subscription(token) {
      return await mockClaims(token, publicKey) ? await memory.read(await sha256Hex(token)) : null;
    },
    async acknowledgeSubscription(_productId, token) {
      const key = await sha256Hex(token);
      const subscription = await memory.read(key);
      if (subscription) {
        await memory.write(key, { ...subscription, acknowledgementState: 'ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED' });
      }
    },
    environment: () => 'mock',
  };
}

const DAY = 24 * 3600 * 1000;
/** A month of Keyzavia Plus, and the grace period after a declined renewal. */
export const MOCK_PERIOD = 30 * DAY;
export const MOCK_GRACE = 3 * DAY;

const iso = (time: number) => new Date(time).toISOString();

/** A subscription as Google Play holds it right after its purchase dialog. */
export function mockSubscription(productId: string, orderId: string, pending: boolean, now: number): PlaySubscription {
  return {
    subscriptionState: pending ? 'SUBSCRIPTION_STATE_PENDING' : 'SUBSCRIPTION_STATE_ACTIVE',
    ...(pending ? {} : { startTime: iso(now) }),
    latestOrderId: orderId,
    acknowledgementState: 'ACKNOWLEDGEMENT_STATE_PENDING',
    lineItems: [{
      productId,
      ...(pending ? {} : { expiryTime: iso(now + MOCK_PERIOD) }),
      autoRenewingPlan: { autoRenewEnabled: true },
    }],
  };
}

export const MOCK_EVENTS = [
  'renew',
  'payment_declined',
  'hold',
  'recover',
  'cancel',
  'restart',
  'expire',
  'pay',
  'abandon',
  'refund',
  'revoke',
] as const;
export type MockEvent = (typeof MOCK_EVENTS)[number];

/** A renewal's order number, the way Google numbers them: `GPA.…..0`, `GPA.…..1`... */
export function nextOrderId(orderId: string | undefined): string {
  const [base, count] = (orderId ?? `GPA.MOCK-${crypto.randomUUID()}`).split('..');
  return `${base}..${count === undefined ? 0 : Number(count) + 1}`;
}

/** What Google Play does to [sub] on [event], and the notification it then sends: the type of a
 * subscription notification, or `voided` for a refund. Null when [event] cannot happen now. */
export function mockTransition(
  sub: PlaySubscription,
  event: MockEvent,
  now: number,
): { subscription: PlaySubscription; notification: number | 'voided' } | null {
  const state = sub.subscriptionState.replace('SUBSCRIPTION_STATE_', '');
  const item = sub.lineItems[0];
  const expiry = Date.parse(item.expiryTime ?? '') || now;
  const to = (
    next: string,
    notification: number | 'voided',
    change: { expiry?: number; autoRenew?: boolean; newOrder?: boolean; start?: boolean } = {},
  ) => ({
    notification,
    subscription: {
      ...sub,
      subscriptionState: `SUBSCRIPTION_STATE_${next}`,
      ...(change.start ? { startTime: iso(now) } : {}),
      ...(change.newOrder ? { latestOrderId: nextOrderId(sub.latestOrderId) } : {}),
      lineItems: [{
        ...item,
        expiryTime: iso(change.expiry ?? expiry),
        autoRenewingPlan: { autoRenewEnabled: change.autoRenew ?? item.autoRenewingPlan?.autoRenewEnabled ?? false },
      }],
    },
  });
  const paying = state === 'ACTIVE' || state === 'IN_GRACE_PERIOD';
  const ended = state === 'EXPIRED' || state === 'PENDING' || state === 'PENDING_PURCHASE_CANCELED';
  switch (event) {
    case 'renew':
      return state === 'ACTIVE' ? to('ACTIVE', 2, { expiry: Math.max(expiry, now) + MOCK_PERIOD, newOrder: true }) : null;
    case 'payment_declined':
      return state === 'ACTIVE' ? to('IN_GRACE_PERIOD', 6, { expiry: now + MOCK_GRACE }) : null;
    case 'hold':
      return paying ? to('ON_HOLD', 5, { expiry: now }) : null;
    case 'recover':
      return state === 'IN_GRACE_PERIOD' || state === 'ON_HOLD'
        ? to('ACTIVE', 1, { expiry: now + MOCK_PERIOD, newOrder: true })
        : null;
    case 'cancel':
      return paying ? to('CANCELED', 3, { autoRenew: false }) : null;
    case 'restart':
      return state === 'CANCELED' && expiry > now ? to('ACTIVE', 7, { autoRenew: true }) : null;
    case 'expire':
      return ended ? null : to('EXPIRED', 13, { expiry: Math.min(expiry, now), autoRenew: false });
    case 'pay':
      return state === 'PENDING' ? to('ACTIVE', 4, { expiry: now + MOCK_PERIOD, start: true }) : null;
    case 'abandon':
      return state === 'PENDING' ? to('PENDING_PURCHASE_CANCELED', 20, { autoRenew: false }) : null;
    case 'refund':
    case 'revoke':
      return state === 'PENDING' || state === 'PENDING_PURCHASE_CANCELED'
        ? null
        : to('EXPIRED', event === 'revoke' ? 12 : 'voided', { expiry: Math.min(expiry, now), autoRenew: false });
  }
}
