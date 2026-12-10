// Checks a Google Play purchase with the store, records it once, grants its rights and
// acknowledges it: a one-time purchase (ADR-043) or a Keyzavia Plus subscription (ADR-048).
// Restoring purchases sends the same request again: it is idempotent.
//
// POST /functions/v1/purchase-verify  {"productId": "kz_theme_...", "purchaseToken": "..."}
// with the user's access token.
// 200 {status: "purchased", rights, token} · 202 {status: "pending"} · 409 cancelled, revoked or
// a subscription that no longer gives access.
import { ACCESS_STATES, storeFor, syncSubscription } from '../_shared/billing.ts';
import { sha256Hex } from '../_shared/crypto.ts';
import { callerId, DatabaseError, fail, rest, rpc, userRights } from '../_shared/server.ts';

const PRODUCT_ID = /^[a-z][a-z0-9_.]{2,99}$/;

const STATUS: Record<string, number> = { unknown_product: 404, product_mismatch: 409, purchase_revoked: 409 };

Deno.serve(async (req) => {
  if (req.method !== 'POST') return fail(405, 'method_not_allowed');
  const userId = await callerId(req);
  if (!userId) return fail(401, 'unauthorized');
  const body = await req.json().catch(() => null);
  const productId: unknown = body?.productId;
  const token: unknown = body?.purchaseToken;
  if (typeof productId !== 'string' || !PRODUCT_ID.test(productId)) return fail(400, 'invalid_product');
  if (typeof token !== 'string' || token.length === 0 || token.length > 4096) return fail(400, 'invalid_token');
  try {
    const store = await storeFor(token);
    if (!store) return fail(503, 'store_unavailable');
    const [product] = await rest<{ type: string }[]>(`products?store_product_id=eq.${productId}&select=type`);
    if (!product) return fail(404, 'unknown_product');
    if (product.type === 'subscription') {
      const subscription = await syncSubscription(store, productId, token, { userId });
      if (!subscription) return fail(400, 'invalid_purchase');
      if (subscription.state === 'pending') return Response.json({ status: 'pending' }, { status: 202 });
      if (!ACCESS_STATES.includes(subscription.state)) return fail(409, 'subscription_ended');
      return Response.json({ status: 'purchased', ...(await userRights(userId)) });
    }
    const purchase = await store.purchase(productId, token);
    if (!purchase) return fail(400, 'invalid_purchase');
    if (purchase.purchaseState === 2) return Response.json({ status: 'pending' }, { status: 202 });
    if (purchase.purchaseState !== 0) return fail(409, 'purchase_cancelled');
    const environment = store.environment(purchase);
    const purchaseId = await rpc<string>('billing_record_purchase', {
      p_user: userId,
      p_product: productId,
      p_token_hash: await sha256Hex(token),
      p_order_id: purchase.orderId ?? null,
      p_purchased_at: new Date(Number(purchase.purchaseTimeMillis)).toISOString(),
      p_environment: environment,
      // The store's API does not give the price paid: the product's reference price is kept.
      p_price_micros: null,
      p_currency: null,
      p_price_source: environment === 'mock' ? 'mock' : 'reference',
    });
    // Google refunds a purchase left unacknowledged for 3 days. A failure here is retried by the
    // next check of the same purchase (the app's restore at start-up).
    try {
      if (purchase.acknowledgementState === 0) await store.acknowledge(productId, token);
      await rest(`purchases?id=eq.${purchaseId}`, {
        method: 'PATCH',
        headers: { Prefer: 'return=minimal' },
        body: JSON.stringify({ acknowledged: true }),
      });
    } catch (error) {
      console.error('purchase-verify: acknowledge failed', String(error));
    }
    return Response.json({ status: 'purchased', ...(await userRights(userId)) });
  } catch (error) {
    if (error instanceof DatabaseError && error.message in STATUS) return fail(STATUS[error.message], error.message);
    // No token or user data in the logs: only which step failed.
    console.error('purchase-verify failed', String(error));
    return fail(500, 'internal_error');
  }
});
