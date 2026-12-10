// Local simulation of Google Play (development only, ADR-008, ADR-043, ADR-049). Plays the part
// of the store's purchase dialog: no payment, a signed token that purchase-verify then checks like
// a real one. For a subscription it also keeps the state "on Google's side" and, on request, makes
// it live (renewal, declined payment, cancellation, refund...) and sends the notification Google
// would send. The router refuses every `mock-*` function unless simulations are allowed.
//
// POST /functions/v1/mock-play        {"productId", "payment"?: "paid" | "pending" | "declined"}
//      → 200 {purchaseToken, orderId} · 402 payment_declined (subscriptions only)
// POST /functions/v1/mock-play/event  {"purchaseToken", "event": "renew" | "cancel" | ...}
//      → 200 {state, handled} · 409 invalid_event: not possible in the current state
// Both with the user's access token: one acts only on its own purchases.
import { mockMemory, PACKAGE_NAME } from '../_shared/billing.ts';
import { importPrivateKey, publicKeyOf, sha256Hex } from '../_shared/crypto.ts';
import {
  MOCK_EVENTS,
  type MockEvent,
  mockClaims,
  mockSubscription,
  mockToken,
  mockTransition,
} from '../_shared/mock-play.ts';
import { callerId, fail, MOCKS_ALLOWED, rest, SUPABASE_URL } from '../_shared/server.ts';

const PRODUCT_ID = /^[a-z][a-z0-9_.]{2,99}$/;
const NOTIFICATIONS_TOKEN = Deno.env.get('PLAY_NOTIFICATIONS_TOKEN') ?? '';
const key = MOCKS_ALLOWED ? importPrivateKey(Deno.env.get('MOCK_SIGNING_KEY')!) : null;

/** Sends play-notifications what Google Play's Pub/Sub would push. */
async function notify(notification: Record<string, unknown>): Promise<boolean> {
  const data = btoa(JSON.stringify({ version: '1.0', packageName: PACKAGE_NAME, eventTimeMillis: String(Date.now()), ...notification }));
  const res = await fetch(
    `${SUPABASE_URL}/functions/v1/play-notifications?token=${encodeURIComponent(NOTIFICATIONS_TOKEN)}`,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        message: { data, messageId: crypto.randomUUID(), publishTime: new Date().toISOString() },
        subscription: 'projects/keyzavia-local/subscriptions/play-notifications',
      }),
    },
  );
  if (!res.ok) throw new Error(`play-notifications ${res.status}`);
  return (await res.json()).handled === true;
}

async function buy(userId: string, body: Record<string, unknown> | null): Promise<Response> {
  const productId = body?.productId;
  const payment = body?.payment ?? 'paid';
  if (typeof productId !== 'string' || !PRODUCT_ID.test(productId)) return fail(400, 'invalid_product');
  if (payment !== 'paid' && payment !== 'pending' && payment !== 'declined') return fail(400, 'invalid_payment');
  const [product] = await rest<{ type: string }[]>(
    `products?store_product_id=eq.${productId}&is_active=is.true&select=type`,
  );
  // Like the store: a product that is not on sale cannot be bought.
  if (!product) return fail(404, 'unknown_product');
  const subscription = product.type === 'subscription';
  // The store's dialog says so and no purchase is made.
  if (subscription && payment === 'declined') return fail(402, 'payment_declined');
  const orderId = `GPA.MOCK-${crypto.randomUUID()}`;
  const purchaseToken = await mockToken(
    { productId, orderId, purchaseTime: Date.now(), account: await sha256Hex(userId) },
    await key!,
  );
  if (subscription) {
    await mockMemory.write(await sha256Hex(purchaseToken), mockSubscription(productId, orderId, payment === 'pending', Date.now()));
  }
  return Response.json({ purchaseToken, orderId });
}

async function event(userId: string, body: Record<string, unknown> | null): Promise<Response> {
  const token = body?.purchaseToken;
  const name = body?.event as MockEvent;
  if (typeof token !== 'string' || !MOCK_EVENTS.includes(name)) return fail(400, 'invalid_event');
  const claims = await mockClaims(token, await publicKeyOf(await key!));
  if (!claims || claims.account !== await sha256Hex(userId)) return fail(404, 'unknown_purchase');
  const tokenHash = await sha256Hex(token);
  const subscription = await mockMemory.read(tokenHash);
  if (!subscription) {
    // A one-time purchase can only be refunded.
    if (name !== 'refund') return fail(409, 'invalid_event');
    const handled = await notify({ voidedPurchaseNotification: { purchaseToken: token, orderId: claims.orderId, productType: 2, refundType: 1 } });
    return Response.json({ state: 'refunded', handled });
  }
  const next = mockTransition(subscription, name, Date.now());
  if (!next) return fail(409, 'invalid_event');
  await mockMemory.write(tokenHash, next.subscription);
  const handled = await notify(
    next.notification === 'voided'
      ? { voidedPurchaseNotification: { purchaseToken: token, orderId: subscription.latestOrderId, productType: 1, refundType: 1 } }
      : { subscriptionNotification: { version: '1.0', notificationType: next.notification, purchaseToken: token, subscriptionId: claims.productId } },
  );
  return Response.json({ state: next.subscription.subscriptionState, handled });
}

Deno.serve(async (req) => {
  if (!key) return fail(404, 'not_found');
  if (req.method !== 'POST') return fail(405, 'method_not_allowed');
  const userId = await callerId(req);
  if (!userId) return fail(401, 'unauthorized');
  const body = await req.json().catch(() => null);
  try {
    return new URL(req.url).pathname.endsWith('/event') ? await event(userId, body) : await buy(userId, body);
  } catch (error) {
    console.error('mock-play failed', String(error));
    return fail(500, 'internal_error');
  }
});
