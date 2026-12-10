// Local simulation of Google Play purchases (development only, ADR-008, ADR-043). Plays the part
// of the store's purchase dialog: no payment, a signed token that purchase-verify then checks like
// a real one. The router refuses every `mock-*` function unless simulations are allowed.
//
// POST /functions/v1/mock-play  {"productId": "kz_theme_..."} with the user's access token.
// 200 {purchaseToken, orderId}
import { importPrivateKey, sha256Hex } from '../_shared/crypto.ts';
import { mockToken } from '../_shared/play.ts';
import { callerId, fail, MOCKS_ALLOWED, rest } from '../_shared/server.ts';

const PRODUCT_ID = /^[a-z][a-z0-9_.]{2,99}$/;
const key = MOCKS_ALLOWED ? importPrivateKey(Deno.env.get('MOCK_SIGNING_KEY')!) : null;

Deno.serve(async (req) => {
  if (!key) return fail(404, 'not_found');
  if (req.method !== 'POST') return fail(405, 'method_not_allowed');
  const userId = await callerId(req);
  if (!userId) return fail(401, 'unauthorized');
  const productId: unknown = (await req.json().catch(() => null))?.productId;
  if (typeof productId !== 'string' || !PRODUCT_ID.test(productId)) return fail(400, 'invalid_product');
  const [product] = await rest<unknown[]>(
    `products?store_product_id=eq.${productId}&type=eq.one_time&is_active=is.true&select=id`,
  );
  // Like the store: a product that is not on sale cannot be bought.
  if (!product) return fail(404, 'unknown_product');
  const orderId = `GPA.MOCK-${crypto.randomUUID()}`;
  const purchaseToken = await mockToken(
    { productId, orderId, purchaseTime: Date.now(), account: await sha256Hex(userId) },
    await key,
  );
  return Response.json({ purchaseToken, orderId });
});
